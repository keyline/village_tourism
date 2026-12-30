<?php

namespace Tests\Feature;

use App\Models\Category;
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
            ->assertJsonStructure(['data' => [['id', 'name']], 'links', 'meta'])
            ->assertDontSee('Guiding');

        $this->assertSame([
            ['id' => $dance->id, 'name' => 'Dance'],
            ['id' => $music->id, 'name' => 'Music'],
        ], $response->json('data'));
        $this->assertDatabaseHas('categories', ['id' => $retired->id, 'status' => 'retired']);
    }
}
