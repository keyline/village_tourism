<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class CategoryManagementTest extends TestCase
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

    public function test_category_routes_require_super_admin(): void
    {
        $category = Category::factory()->create();

        $this->get(route('admin.categories.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.categories.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.store'), ['name' => 'Dance'])->assertRedirect(route('admin.login'));
        $this->get(route('admin.categories.edit', $category))->assertRedirect(route('admin.login'));
        $this->put(route('admin.categories.update', $category), ['name' => 'Music'])->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.retire', $category))->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.disable', $category))->assertRedirect(route('admin.login'));
        $this->post(route('admin.categories.enable', $category))->assertRedirect(route('admin.login'));
        $this->delete(route('admin.categories.destroy', $category))->assertRedirect(route('admin.login'));
        $this->assertSame('active', $category->fresh()->status);
    }

    public function test_admin_can_add_search_edit_and_disable_a_category(): void
    {
        $admin = $this->signIn();
        $this->get(route('admin.categories.create'))->assertOk()->assertSee('Category name');
        $this->post(route('admin.categories.store'), ['name' => 'Dance', 'listing_types' => ['event', 'service']])->assertRedirect(route('admin.categories.index'));
        $category = Category::firstOrFail();

        $this->get(route('admin.categories.index', ['search' => 'Dan']))->assertOk()->assertSee('Dance')->assertSee('aria-current="page"', false)->assertSee('aria-label="Edit Dance"', false)->assertSee('aria-label="Disable Dance"', false);
        $this->get(route('admin.categories.index', ['search' => 'Missing']))->assertOk()->assertDontSee('Dance');
        $this->get(route('admin.categories.edit', $category))->assertOk()->assertSee('Dance');
        $this->put(route('admin.categories.update', $category), ['name' => 'Music', 'listing_types' => ['event', 'service']])->assertRedirect(route('admin.categories.index'));
        Log::spy();
        $this->post(route('admin.categories.retire', $category))->assertRedirect(route('admin.categories.index'));

        Log::shouldHaveReceived('info')->once()->with('Category disabled.', ['category_id' => $category->id, 'admin_id' => $admin->id]);
        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Music', 'status' => 'retired', 'retired_by' => $admin->id]);
        $this->assertNotNull($category->fresh()->retired_at);
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('Music')->assertSee('Inactive')->assertSee(route('admin.categories.edit', $category), false)->assertSee(route('admin.categories.enable', $category), false)->assertSee(route('admin.categories.destroy', $category), false);
        $this->get(route('admin.categories.edit', $category))->assertOk();
        $this->put(route('admin.categories.update', $category), ['name' => 'Changed', 'listing_types' => ['service']])->assertRedirect(route('admin.categories.index'));
        $this->assertSame('retired', $category->fresh()->status);
        $this->post(route('admin.categories.retire', $category))->assertStatus(409);
    }

    public function test_retirement_rejects_unexpected_fields_without_changing_the_category(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Music']);
        Log::spy();

        $this->post(route('admin.categories.retire', $category), ['name' => 'Changed', 'status' => 'retired'])
            ->assertStatus(422);

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Music', 'status' => 'active', 'retired_at' => null, 'retired_by' => null]);
        Log::shouldNotHaveReceived('info');
    }

    public function test_a_tourist_cannot_retire_a_category(): void
    {
        $tourist = User::factory()->create(['role' => 'tourist', 'is_active' => true]);
        $category = Category::factory()->create();
        $this->withCookie('admin_token', app(AdminToken::class)->issue($tourist));

        $this->post(route('admin.categories.retire', $category))->assertRedirect(route('admin.login'));

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'active', 'retired_at' => null, 'retired_by' => null]);
    }

    public function test_category_validation_rejects_duplicates_and_unexpected_status(): void
    {
        $this->signIn();
        Category::factory()->create(['name' => 'Dance']);

        $this->post(route('admin.categories.store'), [])->assertSessionHasErrors('name');
        $this->post(route('admin.categories.store'), ['name' => 'Dance'])->assertSessionHasErrors('name');
        $this->post(route('admin.categories.store'), ['name' => 'D'])->assertSessionHasErrors('name');
        $this->post(route('admin.categories.store'), ['name' => str_repeat('A', 101)])->assertSessionHasErrors('name');
        $this->post(route('admin.categories.store'), ['name' => '<script>'])->assertSessionHasErrors('name');
        $this->post(route('admin.categories.store'), ['name' => 'Music', 'status' => 'retired'])->assertStatus(422);
        $this->assertDatabaseCount('categories', 1);
    }

    public function test_example_categories_seed_once_without_reactivating_retired_categories(): void
    {
        $this->seed(CategorySeeder::class);

        $this->assertDatabaseCount('categories', 6);
        foreach (['Dance', 'Music', 'Handicrafts', 'Food', 'Homestay', 'Guiding'] as $name) {
            $this->assertDatabaseHas('categories', ['name' => $name, 'status' => 'active']);
        }

        $music = Category::where('name', 'Music')->firstOrFail();
        $this->assertSame(['event', 'service'], $music->listing_types);
        $this->assertSame(['accommodation'], Category::where('name', 'Homestay')->firstOrFail()->listing_types);
        $music->update(['listing_types' => ['service']]);
        $dance = Category::where('name', 'Dance')->firstOrFail();
        $dance->forceFill(['status' => 'retired', 'retired_at' => now()])->save();
        $this->seed(CategorySeeder::class);

        $this->assertDatabaseCount('categories', 6);
        $this->assertDatabaseHas('categories', ['id' => $dance->id, 'status' => 'retired']);
        $this->assertSame(['service'], $music->fresh()->listing_types);
    }

    public function test_category_names_are_escaped_in_the_list(): void
    {
        $this->signIn();
        Category::factory()->create(['name' => '<script>alert(1)</script>']);

        $this->get(route('admin.categories.index'))->assertOk()->assertSee('&lt;script&gt;', false)->assertDontSee('<script>alert(1)</script>', false);
    }
}
