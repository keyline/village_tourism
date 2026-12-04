<?php

namespace Tests\Feature;

use App\Models\Village;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ActiveVillageApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_directory_lists_only_active_villages_with_public_fields(): void
    {
        $active = Village::factory()->create(['name' => 'Lake', 'district' => 'Angul', 'state' => 'Odisha']);
        $retired = Village::factory()->create(['name' => 'River', 'district' => 'Angul', 'state' => 'Odisha']);
        $retired->forceFill(['status' => 'retired', 'retired_at' => now()])->save();

        $response = $this->getJson(route('api.v1.villages.index'))
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonStructure(['data' => [['id', 'name', 'district', 'state']], 'links', 'meta'])
            ->assertJsonPath('data.0.id', $active->id)
            ->assertDontSee('River');

        $this->assertSame(['id' => $active->id, 'name' => 'Lake', 'district' => 'Angul', 'state' => 'Odisha'], $response->json('data.0'));

        $this->assertDatabaseHas('villages', ['id' => $retired->id, 'status' => 'retired']);
    }

    public function test_registration_directory_filters_state_and_district_and_paginates(): void
    {
        Village::factory()->create(['name' => 'Lake', 'district' => 'Angul', 'state' => 'Odisha']);
        Village::factory()->create(['name' => 'Forest', 'district' => 'Cuttack', 'state' => 'Odisha']);
        Village::factory()->create(['name' => 'Hill', 'district' => 'Kolkata', 'state' => 'West Bengal']);

        $this->getJson(route('api.v1.villages.index', ['state' => 'Odisha', 'district' => 'Angul']))
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Lake')
            ->assertSee('state=Odisha', false);

        $this->getJson(route('api.v1.villages.index', ['state' => ['Odisha']]))->assertUnprocessable();
    }

    public function test_all_villages_in_a_state_are_available_across_pages(): void
    {
        Village::factory()->count(101)->create(['state' => 'Odisha']);
        Village::factory()->create(['state' => 'Jharkhand']);

        $this->getJson(route('api.v1.villages.index', ['state' => 'Odisha']))
            ->assertOk()->assertJsonCount(100, 'data')->assertJsonPath('meta.last_page', 2)->assertJsonPath('meta.total', 101);
        $this->getJson(route('api.v1.villages.index', ['state' => 'Odisha', 'page' => 2]))
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.state', 'Odisha');
    }

    public function test_retired_village_id_and_details_remain_available_to_existing_references(): void
    {
        $village = Village::factory()->create(['name' => 'Lake', 'district' => 'Angul', 'state' => 'Odisha']);
        $id = $village->id;
        $village->forceFill(['status' => 'retired', 'retired_at' => now()])->save();

        $this->assertSame($id, $village->fresh()->id);
        $this->assertSame('Lake', $village->fresh()->name);
        $this->getJson(route('api.v1.villages.index'))->assertOk()->assertJsonCount(0, 'data');
    }
}
