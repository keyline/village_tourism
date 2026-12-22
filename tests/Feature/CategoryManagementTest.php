<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CategoryManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    public function test_category_management_pages_and_actions_are_not_available(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event']);

        $this->get('/admin/categories')->assertNotFound();
        $this->get('/admin/categories/create')->assertNotFound();
        $this->post('/admin/categories', ['name' => 'Dance'])->assertNotFound();
        $this->get('/admin/categories/'.$category->id.'/edit')->assertNotFound();
        $this->put('/admin/categories/'.$category->id, ['name' => 'Music'])->assertNotFound();
        $this->post('/admin/categories/'.$category->id.'/retire')->assertNotFound();
        $this->post('/admin/categories/'.$category->id.'/enable')->assertNotFound();

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Event', 'status' => 'active']);
    }

    public function test_listing_categories_seed_once_without_reactivating_retired_categories(): void
    {
        Category::factory()->create(['name' => 'Dance']);
        $this->seed(CategorySeeder::class);

        $this->assertDatabaseCount('categories', 4);
        foreach (['Event', 'Product', 'Service', 'Accommodation'] as $name) {
            $this->assertDatabaseHas('categories', ['name' => $name, 'status' => 'active']);
        }

        $event = Category::where('name', 'Event')->firstOrFail();
        $event->forceFill(['status' => 'retired', 'retired_at' => now()])->save();
        $this->seed(CategorySeeder::class);

        $this->assertDatabaseCount('categories', 4);
        $this->assertDatabaseHas('categories', ['id' => $event->id, 'status' => 'retired']);
    }
}
