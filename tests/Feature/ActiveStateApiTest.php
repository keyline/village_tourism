<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ActiveStateApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_states_are_unique_sorted_and_only_include_active_villages(): void
    {
        Village::factory()->create(['name' => 'Lake', 'state' => 'Odisha']);
        Village::factory()->create(['name' => 'River', 'state' => 'Odisha']);
        Village::factory()->create(['name' => 'Forest', 'state' => 'Jharkhand']);
        Village::factory()->create(['state' => 'West Bengal', 'status' => 'retired']);

        $this->getJson(route('api.v1.states.index'))->assertOk()->assertExactJson([
            'data' => [
                ['id' => 'jharkhand', 'name' => 'Jharkhand'],
                ['id' => 'odisha', 'name' => 'Odisha'],
            ],
        ]);
    }

    public function test_no_states_are_available_when_no_villages_are_active(): void
    {
        Village::factory()->create(['status' => 'retired']);

        $this->getJson(route('api.v1.states.index'))->assertOk()->assertExactJson(['data' => []]);
    }

    public function test_disabling_and_enabling_the_last_village_updates_state_choices(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $village = Village::factory()->create(['state' => 'Odisha']);

        $this->post(route('admin.villages.retire', $village))->assertRedirect(route('admin.villages.index'));
        $this->getJson(route('api.v1.states.index'))->assertOk()->assertExactJson(['data' => []]);
        $this->getJson(route('api.v1.villages.index', ['state' => 'Odisha']))->assertOk()->assertJsonCount(0, 'data');
        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'retired']);

        $this->post(route('admin.villages.enable', $village))->assertRedirect(route('admin.villages.index'));
        $this->getJson(route('api.v1.states.index'))->assertOk()->assertExactJson(['data' => [['id' => 'odisha', 'name' => 'Odisha']]]);
        $this->getJson(route('api.v1.villages.index', ['state' => 'Odisha']))->assertOk()->assertJsonPath('data.0.id', $village->id);
        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'active']);
    }
}
