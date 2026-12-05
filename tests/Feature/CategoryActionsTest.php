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

    public function test_disabled_category_can_be_edited_and_enabled_again_with_the_same_id(): void
    {
        $admin = $this->signIn();
        $category = Category::factory()->create(['name' => 'Music', 'listing_types' => ['event', 'service']]);
        Log::spy();

        $this->post(route('admin.categories.disable', $category))->assertRedirect(route('admin.categories.index'));
        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'retired', 'retired_by' => $admin->id]);
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(0, 'data');
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('Inactive')
            ->assertSee('aria-label="Edit Music"', false)->assertSee('aria-label="Enable Music"', false)
            ->assertSee('aria-label="Remove Music"', false)->assertDontSee('aria-label="Disable Music"', false);
        $this->put(route('admin.categories.update', $category), ['name' => 'Folk music', 'listing_types' => ['service']])
            ->assertRedirect(route('admin.categories.index'));
        $this->assertSame('retired', $category->fresh()->status);
        $this->post(route('admin.categories.disable', $category))->assertConflict();

        $this->post(route('admin.categories.enable', $category))->assertRedirect(route('admin.categories.index'));
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $category->id)->assertJsonPath('data.0.name', 'Folk music')
            ->assertJsonPath('data.0.listing_types', ['service']);
        $this->post(route('admin.categories.enable', $category))->assertConflict();
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('aria-label="Disable Folk music"', false)
            ->assertSee('aria-label="Remove Folk music"', false)->assertDontSee('aria-label="Enable Folk music"', false);
        Log::shouldHaveReceived('info')->with('Category disabled.', ['category_id' => $category->id, 'admin_id' => $admin->id])->once();
        Log::shouldHaveReceived('info')->with('Category enabled.', ['category_id' => $category->id, 'admin_id' => $admin->id])->once();
    }

    public function test_previously_retired_category_can_be_enabled_without_recreation(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['status' => 'retired', 'retired_at' => now()]);

        $this->get(route('admin.categories.edit', $category))->assertOk();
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
    public function test_removal_is_soft_and_preserves_existing_listing_details(string $status): void
    {
        $admin = $this->signIn();
        $category = Category::factory()->create(['name' => 'Village crafts', 'status' => $status]);
        $listing = Listing::factory()->create(['category_id' => $category->id, 'status' => 'approved']);
        Log::spy();

        $this->delete(route('admin.categories.destroy', $category))->assertRedirect(route('admin.categories.index'));

        $this->assertSoftDeleted('categories', ['id' => $category->id, 'removed_by' => $admin->id]);
        $this->assertNull(Category::find($category->id));
        $this->assertDatabaseHas('listings', ['id' => $listing->id, 'category_id' => $category->id, 'status' => 'approved', 'submission_version' => 1]);
        $this->assertSame($category->id, $listing->fresh()->category->id);
        $this->get(route('admin.categories.index'))->assertOk()->assertDontSee('Village crafts');
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(0, 'data');
        $this->get(route('admin.categories.edit', $category))->assertNotFound();
        $this->put(route('admin.categories.update', $category), ['name' => 'Changed', 'listing_types' => ['product']])->assertNotFound();
        $this->post(route('admin.categories.enable', $category))->assertNotFound();
        $this->post(route('admin.categories.disable', $category))->assertNotFound();
        $this->delete(route('admin.categories.destroy', $category))->assertNotFound();
        Log::shouldHaveReceived('info')->once()->with('Category removed.', ['category_id' => $category->id, 'admin_id' => $admin->id]);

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
        $category = Category::factory()->create();
        Log::spy();

        $this->post(route('admin.categories.disable', $category), ['removed_by' => 123])->assertUnprocessable();
        $this->post(route('admin.categories.enable', $category), ['status' => 'active'])->assertUnprocessable();
        $this->delete(route('admin.categories.destroy', $category), ['name' => 'Changed'])->assertUnprocessable();

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'active', 'deleted_at' => null, 'removed_by' => null]);
        Log::shouldNotHaveReceived('info');
    }

    public function test_tourist_cannot_manage_categories(): void
    {
        $tourist = User::factory()->create(['role' => 'tourist', 'is_active' => true]);
        $category = Category::factory()->create();
        $this->withCookie('admin_token', app(AdminToken::class)->issue($tourist));

        $this->get(route('admin.categories.edit', $category))->assertRedirect(route('admin.login'));
        $this->put(route('admin.categories.update', $category), ['name' => 'Changed', 'listing_types' => ['service']])->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.disable', $category))->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.enable', $category))->assertRedirect(route('admin.login'));
        $this->delete(route('admin.categories.destroy', $category))->assertRedirect(route('admin.login'));

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'active', 'deleted_at' => null]);
    }

    public function test_reseeding_keeps_removed_categories_hidden_and_names_reserved(): void
    {
        $this->signIn();
        $this->seed(CategorySeeder::class);
        $category = Category::where('name', 'Dance')->firstOrFail();
        $this->delete(route('admin.categories.destroy', $category))->assertRedirect(route('admin.categories.index'));

        $this->seed(CategorySeeder::class);
        $this->assertDatabaseCount('categories', 6);
        $this->assertSoftDeleted('categories', ['id' => $category->id]);
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(5, 'data');
        $this->post(route('admin.categories.store'), ['name' => 'Dance', 'listing_types' => ['event']])->assertSessionHasErrors('name');
    }
}
