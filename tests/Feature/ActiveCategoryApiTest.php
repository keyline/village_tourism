<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Listing;
use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ActiveCategoryApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_directory_returns_only_active_categories_and_selection_fields(): void
    {
        $music = Category::factory()->create(['name' => 'Music']);
        $dance = Category::factory()->create(['name' => 'Dance']);
        $retired = Category::factory()->create(['name' => 'Guiding']);
        $retired->forceFill(['status' => 'retired', 'retired_at' => now()])->save();

        $response = $this->getJson(route('api.v1.categories.index'))
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonStructure(['data' => [['id', 'name', 'listing_types']], 'links', 'meta'])
            ->assertDontSee('Guiding');

        $this->assertSame([
            ['id' => $dance->id, 'name' => 'Dance', 'listing_types' => Listing::TYPES],
            ['id' => $music->id, 'name' => 'Music', 'listing_types' => Listing::TYPES],
        ], $response->json('data'));
        $this->assertDatabaseHas('categories', ['id' => $retired->id, 'status' => 'retired']);
    }

    public function test_admin_retirement_preserves_category_record_and_removes_it_from_new_choices(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $category = Category::factory()->create(['name' => 'Homestay']);
        $categoryId = $category->id;

        $this->getJson(route('api.v1.categories.index'))
            ->assertOk()->assertJsonPath('data.0.id', $categoryId);

        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin))
            ->post(route('admin.categories.retire', $category))
            ->assertRedirect(route('admin.categories.index'));

        $this->assertSame($categoryId, $category->fresh()->id);
        $this->assertSame('Homestay', $category->fresh()->name);
        $this->assertNotNull($category->fresh()->retired_at);
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonCount(0, 'data');
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('Homestay')->assertSee('Inactive');
    }
}
