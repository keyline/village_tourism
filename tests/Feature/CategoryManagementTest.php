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

    public function test_category_list_shows_only_the_four_names_alphabetically(): void
    {
        $this->signIn();
        $this->seed(CategorySeeder::class);
        Category::factory()->create(['name' => 'Dance']);

        $this->get(route('admin.categories.index'))->assertOk()
            ->assertSee('S. No.')
            ->assertSeeInOrder(['<td>1</td>', '<td>Accommodation</td>', '<td>2</td>', '<td>Event</td>', '<td>3</td>', '<td>Product</td>', '<td>4</td>', '<td>Service</td>'], false)
            ->assertDontSee('<td>Dance</td>', false)
            ->assertDontSee('Add category');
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
        $this->assertSame('active', $category->fresh()->status);
    }

    public function test_admin_can_search_retire_and_reactivate_a_fixed_category(): void
    {
        $admin = $this->signIn();
        $this->seed(CategorySeeder::class);
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('Listing Category Master');
        $category = Category::where('name', 'Event')->firstOrFail();

        $this->get(route('admin.categories.index', ['search' => 'Eve']))->assertOk()->assertSee('Event')->assertSee('aria-current="page"', false)->assertSee('aria-label="Deactivate Event"', false);
        $this->get(route('admin.categories.index', ['search' => 'Missing']))->assertOk()->assertDontSee('<td>Event</td>', false);
        Log::spy();
        $this->post(route('admin.categories.retire', $category))->assertRedirect(route('admin.categories.index'));

        Log::shouldHaveReceived('info')->once()->with('Category retired.', ['category_id' => $category->id, 'admin_id' => $admin->id]);
        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Event', 'status' => 'retired', 'retired_by' => $admin->id]);
        $this->assertNotNull($category->fresh()->retired_at);
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('Event')->assertSee('Inactive')->assertSee('aria-label="Activate Event"', false)->assertDontSee(route('admin.categories.edit', $category), false)->assertDontSee(route('admin.categories.retire', $category), false);
        $this->post(route('admin.categories.retire', $category))->assertStatus(409);

        $this->post(route('admin.categories.enable', $category))->assertRedirect(route('admin.categories.index'));
        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'active', 'retired_at' => null, 'retired_by' => null]);
    }

    public function test_retirement_rejects_unexpected_fields_without_changing_the_category(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event']);
        Log::spy();

        $this->post(route('admin.categories.retire', $category), ['name' => 'Changed', 'status' => 'retired'])
            ->assertStatus(422);

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Event', 'status' => 'active', 'retired_at' => null, 'retired_by' => null]);
        Log::shouldNotHaveReceived('info');
    }

    public function test_a_tourist_cannot_retire_a_category(): void
    {
        $tourist = User::factory()->create(['role' => 'tourist', 'is_active' => true]);
        $category = Category::factory()->create(['name' => 'Event']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($tourist));

        $this->post(route('admin.categories.retire', $category))->assertRedirect(route('admin.login'));

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'status' => 'active', 'retired_at' => null, 'retired_by' => null]);
    }

    public function test_admin_cannot_add_or_rename_fixed_categories(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event']);
        $this->get(route('admin.categories.create'))->assertNotFound();
        $this->post(route('admin.categories.store'), ['name' => 'Dance'])->assertNotFound();
        $this->get(route('admin.categories.edit', $category))->assertNotFound();
        $this->put(route('admin.categories.update', $category), ['name' => 'Music'])->assertNotFound();
        $this->assertDatabaseCount('categories', 1);
    }

    public function test_listing_categories_seed_once_without_reactivating_retired_categories(): void
    {
        Category::factory()->create(['name' => 'Dance']);
        $this->seed(CategorySeeder::class);

        $this->assertSame(4, Category::query()->count());
        $this->assertDatabaseCount('categories', 5);
        $this->assertSoftDeleted('categories', ['name' => 'Dance']);
        foreach (['Event', 'Product', 'Service', 'Accommodation'] as $name) {
            $this->assertDatabaseHas('categories', ['name' => $name, 'status' => 'active']);
        }

        $event = Category::where('name', 'Event')->firstOrFail();
        $event->forceFill(['status' => 'retired', 'retired_at' => now()])->save();
        $this->seed(CategorySeeder::class);

        $this->assertSame(4, Category::query()->count());
        $this->assertDatabaseCount('categories', 5);
        $this->assertSoftDeleted('categories', ['name' => 'Dance']);
        $this->assertDatabaseHas('categories', ['id' => $event->id, 'status' => 'retired']);
    }

    public function test_other_category_names_are_absent_from_the_master_list(): void
    {
        $this->signIn();
        Category::factory()->create(['name' => '<script>alert(1)</script>']);

        $this->get(route('admin.categories.index'))->assertOk()->assertDontSee('&lt;script&gt;', false)->assertDontSee('<script>alert(1)</script>', false);
    }
}
