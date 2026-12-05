<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\District;
use App\Models\OfferingType;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MasterDeactivationTest extends TestCase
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

    public function test_deactivation_routes_require_super_admin(): void
    {
        $state = State::where('name', 'Odisha')->firstOrFail();
        $this->post(route('admin.states.disable', $state))->assertRedirect(route('admin.login'));
        $this->get(route('admin.states.index'))->assertRedirect(route('admin.login'));
        $this->assertSame('active', $state->fresh()->status);
    }

    public function test_state_deactivation_removes_it_from_new_district_and_taluka_choices(): void
    {
        $this->signIn();
        $state = State::where('name', 'Odisha')->firstOrFail();
        $this->post(route('admin.states.disable', $state), ['status' => 'disabled'])->assertStatus(422);
        $this->post(route('admin.states.disable', $state))->assertRedirect(route('admin.states.index'));
        $this->assertSame('disabled', $state->fresh()->status);
        $this->assertNotNull($state->fresh()->disabled_by);
        $this->get(route('admin.states.index'))->assertOk()->assertSee('aria-label="Activate Odisha"', false);
        $this->get(route('admin.districts.create'))->assertOk()->assertDontSee('<option value="'.$state->id.'">Odisha</option>', false);
        $this->get(route('admin.talukas.create'))->assertOk()->assertDontSee('<option value="'.$state->id.'">Odisha</option>', false);
        $this->post(route('admin.states.disable', $state))->assertStatus(409);
        $this->post(route('admin.states.enable', $state))->assertRedirect(route('admin.states.index'));
        $this->assertSame('active', $state->fresh()->status);
    }

    public function test_remaining_masters_can_be_deactivated_and_reactivated_without_deletion(): void
    {
        $this->signIn();
        $state = State::where('name', 'Odisha')->firstOrFail();
        $district = District::create(['state_id' => $state->id, 'name' => 'Koraput']);
        $records = [
            ['talukas', Taluka::create(['state_id' => $state->id, 'district_id' => $district->id, 'name' => 'Kotpad'])],
            ['accommodation-types', AccommodationType::create(['name' => 'Hotel'])],
            ['offering-types', OfferingType::create(['name' => 'Handloom'])],
        ];

        foreach ($records as [$routePrefix, $record]) {
            $this->get(route('admin.'.$routePrefix.'.index'))->assertOk()->assertSee('aria-label="Deactivate '.$record->name.'"', false);
            $this->post(route('admin.'.$routePrefix.'.disable', $record), ['status' => 'disabled'])->assertStatus(422);
            $this->post(route('admin.'.$routePrefix.'.disable', $record))->assertRedirect(route('admin.'.$routePrefix.'.index'));
            $this->assertSame('disabled', $record->fresh()->status);
            $this->assertNotNull($record->fresh()->disabled_at);
            $this->assertNotNull($record->fresh()->disabled_by);
            $this->get(route('admin.'.$routePrefix.'.edit', $record))->assertStatus(409);
            $this->post(route('admin.'.$routePrefix.'.disable', $record))->assertStatus(409);
            $this->get(route('admin.'.$routePrefix.'.index'))->assertOk()->assertSee('aria-label="Activate '.$record->name.'"', false);
            $this->post(route('admin.'.$routePrefix.'.enable', $record))->assertRedirect(route('admin.'.$routePrefix.'.index'));
            $this->assertSame('active', $record->fresh()->status);
            $this->assertNull($record->fresh()->disabled_at);
        }

        $this->assertDatabaseCount('talukas', 1);
        $this->assertDatabaseCount('accommodation_types', 1);
        $this->assertDatabaseCount('offering_types', 1);
    }
}
