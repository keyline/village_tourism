<?php

namespace Tests\Feature;

use App\Models\ProductCategory;
use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ProductCategoryManagementTest extends TestCase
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

    public function test_categories_seed_and_admin_can_manage_them(): void
    {
        foreach (['Baskets', 'Trays', 'Wall plates'] as $name) {
            $this->assertDatabaseHas('product_categories', ['name' => $name, 'status' => 'active']);
        }
        $this->get(route('admin.product-categories.index'))->assertRedirect(route('admin.login'));
        $this->signIn();
        $this->get(route('admin.product-categories.index'))->assertOk()
            ->assertSee('Product/Service Category')
            ->assertDontSee('Product Category Master')
            ->assertDontSee('Product Categories');
        $this->get(route('admin.product-categories.create'))->assertOk()->assertSee('Add Product/Service Category');
        $this->post(route('admin.product-categories.store'), ['name' => 'Mats'])
            ->assertRedirect()
            ->assertSessionHas('status', 'Product/Service Category added.');
        $category = ProductCategory::query()->where('name', 'Mats')->firstOrFail();
        $this->get(route('admin.product-categories.index', ['search' => 'Mats']))->assertOk()->assertSee('Mats');
        $this->get(route('admin.product-categories.edit', $category))->assertOk()->assertSee('Edit Product/Service Category');
        $this->put(route('admin.product-categories.update', $category), ['version' => $category->fresh()->version, ...['name' => 'Floor mats']])->assertRedirect();
        $this->post(route('admin.product-categories.disable', $category))->assertRedirect();
        $this->assertSame('disabled', $category->fresh()->status);
        $this->get(route('admin.product-categories.edit', $category))->assertConflict();
        $this->post(route('admin.product-categories.enable', $category))->assertRedirect();
        $this->assertSame('active', $category->fresh()->status);
        $this->post(route('admin.product-categories.store'), ['name' => 'Baskets'])->assertSessionHasErrors('name');
    }
}
