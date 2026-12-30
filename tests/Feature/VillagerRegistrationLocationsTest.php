<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\State;
use App\Models\Village;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class VillagerRegistrationLocationsTest extends TestCase
{
    use RefreshDatabase;

    public function test_states_only_request_does_not_query_districts_or_villages(): void
    {
        DB::enableQueryLog();
        try {
            $this->getJson('/api/v1/registration-locations')->assertOk()
                ->assertJsonFragment(['id' => 'odisha', 'name' => 'Odisha'])
                ->assertJsonPath('data.districts', [])
                ->assertJsonPath('data.villages', [])
                ->assertJsonPath('meta.last_page', 1);
            $queries = DB::getQueryLog();
        } finally {
            DB::disableQueryLog();
            DB::flushQueryLog();
        }
        $this->assertCount(1, $queries);
    }

    public function test_registration_locations_use_active_masters_and_canonical_names(): void
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->create(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id,
            'state' => 'Old name', 'district' => 'Old district']);
        Village::factory()->create(['state' => 'Odisha']);
        $this->getJson('/api/v1/registration-locations')->assertOk()->assertJsonCount(0, 'data.villages')
            ->assertJsonFragment(['id' => 'odisha', 'name' => 'Odisha']);
        $this->getJson('/api/v1/registration-locations?state=Odisha')->assertOk()
            ->assertJsonCount(1, 'data.villages')->assertJsonPath('data.villages.0.id', $village->id)
            ->assertJsonPath('data.villages.0.state_id', $state->id)
            ->assertJsonPath('data.villages.0.district_id', $district->id)
            ->assertJsonPath('data.villages.0.state', 'Odisha')->assertJsonPath('data.villages.0.district', 'Koraput');
        $district->forceFill(['status' => 'inactive'])->save();
        $this->getJson('/api/v1/registration-locations?state=Odisha')->assertOk()->assertJsonCount(0, 'data.villages');
        $state->forceFill(['status' => 'inactive'])->save();
        $this->getJson('/api/v1/registration-locations')->assertOk()->assertJsonMissing(['id' => 'odisha']);
        $this->getJson('/api/v1/registration-locations?state[]=Odisha')->assertUnprocessable();
    }

    public function test_registration_villages_are_paginated_and_inactive_or_mismatched_locations_are_hidden(): void
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->create(['state_id' => $state->id, 'name' => 'Koraput']);
        Village::factory()->count(101)->create(['state_id' => $state->id, 'district_id' => $district->id]);
        Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'status' => 'retired']);
        $other = State::query()->where('name', 'Jharkhand')->firstOrFail();
        Village::factory()->create(['state_id' => $other->id, 'district_id' => $district->id]);
        $this->getJson('/api/v1/registration-locations?state=Odisha')->assertOk()
            ->assertJsonCount(100, 'data.villages')->assertJsonPath('meta.last_page', 2);
        $this->getJson('/api/v1/registration-locations?state=Odisha&page=2')->assertOk()->assertJsonCount(1, 'data.villages');
        $this->getJson('/api/v1/registration-locations?state=Jharkhand')->assertOk()->assertJsonCount(0, 'data.villages');
    }
}
