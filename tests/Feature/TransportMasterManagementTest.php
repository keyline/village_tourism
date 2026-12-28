<?php

namespace Tests\Feature;

use App\Models\Airport;
use App\Models\RailStation;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\TransportMasterSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TransportMasterManagementTest extends TestCase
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

    public function test_only_super_admin_can_manage_transport_masters(): void
    {
        $this->get(route('admin.airports.index'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.airports.store'), ['name' => 'Jeypore Airport'])->assertRedirect(route('admin.login'));
        $this->get(route('admin.rail-stations.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.rail-stations.store'), ['name' => 'Koraput Junction'])->assertRedirect(route('admin.login'));
        $airport = Airport::create(['name' => 'Jeypore Airport']);
        $station = RailStation::create(['name' => 'Koraput Junction']);
        $this->post(route('admin.airports.disable', $airport))->assertRedirect(route('admin.login'));
        $this->post(route('admin.rail-stations.disable', $station))->assertRedirect(route('admin.login'));
        $this->assertSame('active', $airport->fresh()->status);
        $this->assertSame('active', $station->fresh()->status);
        $this->assertDatabaseCount('airports', 1);
        $this->assertDatabaseCount('rail_stations', 1);
    }

    public function test_admin_can_add_and_edit_one_airport_and_station_per_row(): void
    {
        $this->signIn();
        $this->post(route('admin.airports.store'), ['name' => 'Jeypore Airport'])->assertRedirect(route('admin.airports.index'));
        $this->post(route('admin.rail-stations.store'), ['name' => 'Koraput Junction'])->assertRedirect(route('admin.rail-stations.index'));
        $airport = Airport::firstOrFail();
        $station = RailStation::firstOrFail();
        $this->get(route('admin.airports.index'))->assertOk()->assertSee('Jeypore Airport');
        $this->get(route('admin.rail-stations.index'))->assertOk()->assertSee('Koraput Junction');
        $this->put(route('admin.airports.update', $airport), ['version' => $airport->fresh()->version, ...['name' => 'Visakhapatnam Airport']])->assertRedirect(route('admin.airports.index'));
        $this->put(route('admin.rail-stations.update', $station), ['version' => $station->fresh()->version, ...['name' => 'Baripada Railway Station']])->assertRedirect(route('admin.rail-stations.index'));
        $this->assertDatabaseHas('airports', ['id' => $airport->id, 'name' => 'Visakhapatnam Airport']);
        $this->assertDatabaseHas('rail_stations', ['id' => $station->id, 'name' => 'Baripada Railway Station']);
    }

    public function test_duplicate_and_unexpected_values_are_rejected(): void
    {
        $this->signIn();
        Airport::create(['name' => 'Jeypore Airport']);
        RailStation::create(['name' => 'Koraput Junction']);
        $this->post(route('admin.airports.store'), ['name' => 'Jeypore Airport'])->assertSessionHasErrors('name');
        $this->post(route('admin.rail-stations.store'), ['name' => 'Koraput Junction'])->assertSessionHasErrors('name');
        $this->post(route('admin.airports.store'), ['name' => 'Other Airport', 'status' => 'active'])->assertStatus(422);
        $this->post(route('admin.rail-stations.store'), ['name' => '<script>'])->assertSessionHasErrors('name');
        $this->assertDatabaseCount('airports', 1);
        $this->assertDatabaseCount('rail_stations', 1);
    }

    public function test_demo_data_creates_one_record_per_transport_name(): void
    {
        $this->seed(TransportMasterSeeder::class);
        $this->seed(TransportMasterSeeder::class);

        $this->assertDatabaseCount('airports', 5);
        $this->assertDatabaseCount('rail_stations', 5);
        $this->assertDatabaseHas('airports', ['name' => 'Jeypore Airport']);
        $this->assertDatabaseHas('rail_stations', ['name' => 'Koraput Junction']);
    }

    public function test_admin_can_disable_and_enable_both_transport_records(): void
    {
        $this->signIn();
        $airport = Airport::create(['name' => 'Jeypore Airport']);
        $station = RailStation::create(['name' => 'Koraput Junction']);

        $this->get(route('admin.airports.index'))->assertOk()->assertSee('aria-label="Deactivate Jeypore Airport"', false);
        $this->get(route('admin.rail-stations.index'))->assertOk()->assertSee('aria-label="Deactivate Koraput Junction"', false);
        $this->post(route('admin.airports.disable', $airport))->assertRedirect(route('admin.airports.index'));
        $this->post(route('admin.rail-stations.disable', $station))->assertRedirect(route('admin.rail-stations.index'));

        $this->assertSame('disabled', $airport->fresh()->status);
        $this->assertNotNull($airport->fresh()->disabled_at);
        $this->assertNotNull($airport->fresh()->disabled_by);
        $this->assertSame('disabled', $station->fresh()->status);
        $this->assertNotNull($station->fresh()->disabled_at);
        $this->assertNotNull($station->fresh()->disabled_by);
        $this->get(route('admin.airports.index'))->assertOk()->assertSee('Inactive')->assertSee('aria-label="Activate Jeypore Airport"', false);
        $this->get(route('admin.rail-stations.index'))->assertOk()->assertSee('Inactive')->assertSee('aria-label="Activate Koraput Junction"', false);
        $this->get(route('admin.airports.edit', $airport))->assertStatus(409);
        $this->put(route('admin.rail-stations.update', $station), ['version' => $station->fresh()->version, ...['name' => 'Changed']])->assertStatus(409);
        $this->post(route('admin.airports.disable', $airport))->assertRedirect();
        $this->post(route('admin.rail-stations.disable', $station))->assertRedirect();

        $this->post(route('admin.airports.enable', $airport))->assertRedirect(route('admin.airports.index'));
        $this->post(route('admin.rail-stations.enable', $station))->assertRedirect(route('admin.rail-stations.index'));
        $this->assertSame('active', $airport->fresh()->status);
        $this->assertNull($airport->fresh()->disabled_at);
        $this->assertSame('active', $station->fresh()->status);
        $this->assertNull($station->fresh()->disabled_at);
    }

    public function test_disable_rejects_unexpected_fields(): void
    {
        $this->signIn();
        $airport = Airport::create(['name' => 'Jeypore Airport']);
        $station = RailStation::create(['name' => 'Koraput Junction']);

        $this->post(route('admin.airports.disable', $airport), ['status' => 'disabled'])->assertStatus(422);
        $this->post(route('admin.rail-stations.disable', $station), ['status' => 'disabled'])->assertStatus(422);
        $this->assertSame('active', $airport->fresh()->status);
        $this->assertSame('active', $station->fresh()->status);
    }
}
