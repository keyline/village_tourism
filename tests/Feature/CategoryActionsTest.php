<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Listing;
use App\Models\User;
use App\Services\AdminToken;
use App\Services\VillagerSession;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CategoryActionsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): User
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    public function test_fixed_category_can_be_deactivated_and_reactivated_without_editing_or_recreation(): void
    {
        $admin = $this->signIn();
        $category = Category::factory()->create(['name' => 'Service', 'listing_types' => ['service']]);
        Log::spy();

        $this->post(route('admin.categories.retire', $category))->assertRedirect(route('admin.categories.index'));
        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'retired', 'retired_by' => $admin->id]);
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(0, 'data');
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('Inactive')
            ->assertDontSee('aria-label="Edit Service"', false)->assertSee('aria-label="Activate Service"', false)
            ->assertDontSee('aria-label="Remove Service"', false)->assertDontSee('aria-label="Deactivate Service"', false);
        $this->put(route('admin.categories.update', $category), ['name' => 'Folk music', 'listing_types' => ['service']])
            ->assertNotFound();
        $this->assertSame('retired', $category->fresh()->status);
        $this->post(route('admin.categories.retire', $category))->assertConflict();

        $this->post(route('admin.categories.enable', $category))->assertRedirect(route('admin.categories.index'));
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $category->id)->assertJsonPath('data.0.name', 'Service')
            ->assertJsonPath('data.0.listing_types', ['service']);
        $this->post(route('admin.categories.enable', $category))->assertConflict();
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('aria-label="Deactivate Service"', false)
            ->assertDontSee('aria-label="Remove Service"', false)->assertDontSee('aria-label="Activate Service"', false);
        Log::shouldHaveReceived('info')->with('Category retired.', ['category_id' => $category->id, 'admin_id' => $admin->id])->once();
        Log::shouldHaveReceived('info')->with('Category enabled.', ['category_id' => $category->id, 'admin_id' => $admin->id])->once();
    }

    public function test_previously_retired_category_can_be_enabled_without_recreation(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event', 'status' => 'retired', 'retired_at' => now()]);

        $this->get(route('admin.categories.edit', $category))->assertNotFound();
        $this->post(route('admin.categories.enable', $category))->assertRedirect(route('admin.categories.index'));

        $this->assertDatabaseCount('categories', 1);
        $this->assertSame('active', $category->fresh()->status);
    }

    /** @return array<string, array{string}> */
    public static function categoryStatuses(): array
    {
        return ['active' => ['active'], 'inactive' => ['retired']];
    }

    #[DataProvider('categoryStatuses')]
    public function test_old_soft_deleted_categories_preserve_existing_listing_details(string $status): void
    {
        $admin = $this->signIn();
        $category = Category::factory()->create(['name' => 'Village crafts', 'status' => $status]);
        $listing = Listing::factory()->create(['category_id' => $category->id, 'status' => 'approved']);
        Log::spy();

        $this->delete('/admin/categories/'.$category->id)->assertStatus(405);
        $category->forceFill(['removed_by' => $admin->id])->save();
        $category->delete();

        $this->assertSoftDeleted('categories', ['id' => $category->id, 'removed_by' => $admin->id]);
        $this->assertNull(Category::find($category->id));
        $this->assertDatabaseHas('listings', ['id' => $listing->id, 'category_id' => $category->id, 'status' => 'approved', 'submission_version' => 1]);
        $this->assertSame($category->id, $listing->fresh()->category->id);
        $this->get(route('admin.categories.index'))->assertOk()->assertDontSee('Village crafts');
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(0, 'data');
        $this->get(route('admin.categories.edit', $category))->assertNotFound();
        $this->put(route('admin.categories.update', $category), ['name' => 'Changed', 'listing_types' => ['product']])->assertNotFound();
        $this->post(route('admin.categories.enable', $category))->assertNotFound();
        $this->post(route('admin.categories.retire', $category))->assertNotFound();
        $this->delete('/admin/categories/'.$category->id)->assertStatus(405);
        Log::shouldNotHaveReceived('info');

        $this->withToken(app(VillagerSession::class)->issue($listing->owner->phone));
        $this->getJson('/api/v1/villager/listings/'.$listing->id)->assertOk()
            ->assertJsonPath('data.category.id', $category->id)->assertJsonPath('data.category.name', 'Village crafts')
            ->assertJsonMissingPath('data.category.deleted_at')->assertJsonMissingPath('data.category.removed_by');
        $this->getJson('/api/v1/villager/listings')->assertOk()->assertJsonPath('data.0.category.id', $category->id);

        $data = [
            'title' => 'Handmade village artwork', 'description' => 'Artwork created by our local village artists.',
            'type' => 'product', 'category_id' => $category->id, 'price' => 250, 'price_unit' => 'piece',
            'photos' => ['assets/images/craft.jpg'], 'submission_version' => 0,
        ];
        $this->postJson('/api/v1/villager/listings', $data)->assertUnprocessable()->assertJsonValidationErrors('category_id');
        $this->putJson('/api/v1/villager/listings/'.$listing->id, [...$data, 'submission_version' => 1])
            ->assertUnprocessable()->assertJsonValidationErrors('category_id');
        $this->assertDatabaseCount('listings', 1);
    }

    public function test_actions_reject_unexpected_fields_without_mutation(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Product']);
        Log::spy();

        $this->post(route('admin.categories.retire', $category), ['removed_by' => 123])->assertUnprocessable();
        $this->post(route('admin.categories.enable', $category), ['status' => 'active'])->assertUnprocessable();
        $this->delete('/admin/categories/'.$category->id, ['name' => 'Changed'])->assertStatus(405);

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'active', 'deleted_at' => null, 'removed_by' => null]);
        Log::shouldNotHaveReceived('info');
    }

    public function test_tourist_cannot_manage_categories(): void
    {
        $tourist = User::factory()->create(['role' => 'tourist', 'is_active' => true]);
        $category = Category::factory()->create(['name' => 'Product']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($tourist));

        $this->get(route('admin.categories.edit', $category))->assertRedirect(route('admin.login'));
        $this->put(route('admin.categories.update', $category), ['name' => 'Changed', 'listing_types' => ['service']])->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.retire', $category))->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.enable', $category))->assertRedirect(route('admin.login'));
        $this->delete('/admin/categories/'.$category->id)->assertStatus(405);

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'active', 'deleted_at' => null]);
    }

    public function test_reseeding_keeps_removed_categories_hidden_and_names_reserved(): void
    {
        $this->signIn();
        $this->seed(CategorySeeder::class);
        $category = Category::where('name', 'Product')->firstOrFail();
        $this->delete('/admin/categories/'.$category->id)->assertStatus(405);
        $category->delete();

        $this->seed(CategorySeeder::class);
        $this->assertDatabaseCount('categories', 4);
        $this->assertSoftDeleted('categories', ['id' => $category->id]);
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(3, 'data');
        $this->post(route('admin.categories.store'), ['name' => 'Product', 'listing_types' => ['event']])->assertNotFound();
    }
}
