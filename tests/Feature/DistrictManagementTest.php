<?php

namespace Tests\Feature;

use App\Models\Airport;
use App\Models\District;
use App\Models\Headquarter;
use App\Models\RailStation;
use App\Models\State;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\DistrictSeeder;
use Database\Seeders\HeadquarterSeeder;
use Database\Seeders\TransportMasterSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DistrictManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $this->seed(TransportMasterSeeder::class);
        $this->seed(HeadquarterSeeder::class);
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    /** @return array<string, mixed> */
    private function districtData(): array
    {
        return [
            'state_id' => State::where('name', 'Odisha')->value('id'),
            'name' => 'Koraput',
            'airport_ids' => Airport::whereIn('name', ['Jeypore Airport', 'Jagdalpur Airport'])->pluck('id')->all(),
            'rail_station_ids' => RailStation::whereIn('name', ['Koraput Junction', 'Jeypore Railway Station'])->pluck('id')->all(),
            'headquarter_ids' => Headquarter::whereIn('name', ['Koraput', 'Jeypore'])->pluck('id')->all(),
            'pins' => ['764020', '764021'],
            'by_road' => "NH 26\nState highways",
        ];
    }

    public function test_district_routes_require_super_admin(): void
    {
        $this->get(route('admin.districts.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.districts.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.districts.store'), $this->districtData())->assertRedirect(route('admin.login'));
        $this->assertDatabaseCount('districts', 0);
    }

    public function test_admin_can_save_multiple_master_links_and_pin_tags(): void
    {
        $this->signIn();
        $this->get(route('admin.districts.create'))
            ->assertOk()
            ->assertSee('Search by air')
            ->assertSee('Search by rail')
            ->assertSee('Search nearest hq')
            ->assertSee('type="checkbox" name="airport_ids[]"', false)
            ->assertSee('PIN codes')
            ->assertDontSee('name="short_description"', false)
            ->assertDontSee('id="district-description"', false)
            ->assertDontSee('Hold Ctrl or Command');
        $this->post(route('admin.districts.store'), $this->districtData())->assertRedirect(route('admin.districts.index'));
        $district = District::firstOrFail();

        $this->assertSame('Odisha', $district->state->name);
        $this->assertCount(2, $district->airports);
        $this->assertCount(2, $district->railStations);
        $this->assertCount(2, $district->headquarters);
        $this->assertSame(['764020', '764021'], $district->pins()->orderBy('pin')->pluck('pin')->all());
        $this->assertNull($district->short_description);
        $this->assertNull($district->description);
        $this->get(route('admin.districts.index'))
            ->assertOk()
            ->assertSee('By air')
            ->assertSee('By rail')
            ->assertSee('Jeypore Airport')
            ->assertSee('Jagdalpur Airport')
            ->assertSee('Koraput Junction')
            ->assertSee('Jeypore Railway Station');
        $this->get(route('admin.districts.edit', $district))->assertOk()->assertSee('764020')->assertSee('Jeypore Airport')->assertSee('admin-multi-select-tag');

        $data = $this->districtData();
        $data['airport_ids'] = [Airport::where('name', 'Visakhapatnam Airport')->value('id')];
        $data['pins'] = ['764022'];
        $this->put(route('admin.districts.update', $district), ['version' => $district->fresh()->version, ...$data])->assertRedirect(route('admin.districts.index'));
        $this->assertSame(['Visakhapatnam Airport'], $district->fresh()->airports->pluck('name')->all());
        $this->assertSame(['764022'], $district->fresh()->pins->pluck('pin')->all());
    }

    public function test_invalid_pins_and_disabled_master_choices_are_rejected(): void
    {
        $this->signIn();
        $data = $this->districtData();
        $data['pins'] = ['764020', '764020'];
        $this->post(route('admin.districts.store'), $data)->assertSessionHasErrors('pins.1');
        $data['pins'] = ['12345'];
        $this->post(route('admin.districts.store'), $data)->assertSessionHasErrors('pins.0');
        $data = $this->districtData();
        Airport::whereKey($data['airport_ids'][0])->update(['status' => 'disabled']);
        $this->post(route('admin.districts.store'), $data)->assertSessionHasErrors('airport_ids.0');
        $data = $this->districtData();
        $data['headquarter_ids'] = [Headquarter::create(['name' => 'Other state HQ', 'state_id' => State::where('name', 'Jharkhand')->value('id')])->id];
        $this->post(route('admin.districts.store'), $data)->assertSessionHasErrors('headquarter_ids.0');
        $data = $this->districtData();
        $data['status'] = 'active';
        $this->post(route('admin.districts.store'), $data)->assertStatus(422);
        $this->assertDatabaseCount('districts', 0);
    }

    public function test_removed_description_fields_are_rejected_and_not_stored(): void
    {
        $this->signIn();
        $data = $this->districtData();
        $data['short_description'] = 'Eastern Ghats landscapes';
        $data['description'] = 'District description.';

        $this->post(route('admin.districts.store'), $data)->assertStatus(422);

        $this->assertDatabaseCount('districts', 0);
    }

    public function test_only_state_and_district_name_are_required_when_creating_or_editing(): void
    {
        $this->signIn();
        $stateId = State::where('name', 'Odisha')->value('id');

        $this->post(route('admin.districts.store'), [])->assertSessionHasErrors(['state_id', 'name']);
        $this->post(route('admin.districts.store'), ['state_id' => $stateId, 'name' => 'Optional links district'])
            ->assertRedirect(route('admin.districts.index'));

        $district = District::where('name', 'Optional links district')->firstOrFail();
        $this->assertCount(0, $district->airports);
        $this->assertCount(0, $district->railStations);
        $this->assertCount(0, $district->headquarters);
        $this->assertCount(0, $district->pins);

        $this->put(route('admin.districts.update', $district), ['version' => $district->fresh()->version, ...['state_id' => $stateId, 'name' => 'Updated district']])
            ->assertRedirect(route('admin.districts.index'));
        $this->assertSame('Updated district', $district->fresh()->name);
    }

    public function test_omitted_optional_fields_clear_existing_district_links(): void
    {
        $this->signIn();
        $this->post(route('admin.districts.store'), $this->districtData())->assertRedirect(route('admin.districts.index'));
        $district = District::firstOrFail();

        $this->put(route('admin.districts.update', $district), ['version' => $district->fresh()->version, ...[
            'state_id' => $district->state_id,
            'name' => $district->name,
        ]])->assertRedirect(route('admin.districts.index'));

        $this->assertCount(0, $district->fresh()->airports);
        $this->assertCount(0, $district->fresh()->railStations);
        $this->assertCount(0, $district->fresh()->headquarters);
        $this->assertCount(0, $district->fresh()->pins);
    }

    public function test_demo_districts_are_seeded_once_under_odisha(): void
    {
        $this->seed(DistrictSeeder::class);
        $this->seed(DistrictSeeder::class);

        $this->assertDatabaseCount('districts', 2);
        $this->assertDatabaseHas('districts', ['name' => 'Koraput', 'state_id' => State::where('name', 'Odisha')->value('id')]);
        $this->assertSame(['764020'], District::where('name', 'Koraput')->firstOrFail()->pins->pluck('pin')->all());
    }

    public function test_admin_can_disable_and_enable_a_district_without_losing_links(): void
    {
        $this->signIn();
        $this->post(route('admin.districts.store'), $this->districtData())->assertRedirect(route('admin.districts.index'));
        $district = District::firstOrFail();

        $this->post(route('admin.districts.disable', $district), ['status' => 'disabled'])->assertStatus(422);
        $this->post(route('admin.districts.disable', $district))->assertRedirect(route('admin.districts.index'));
        $this->assertSame('disabled', $district->fresh()->status);
        $this->assertNotNull($district->fresh()->disabled_by);
        $this->get(route('admin.districts.edit', $district))->assertStatus(409);
        $this->put(route('admin.districts.update', $district), ['version' => $district->fresh()->version, ...$this->districtData()])->assertStatus(409);
        $this->post(route('admin.districts.disable', $district))->assertRedirect();

        $this->post(route('admin.districts.enable', $district))->assertRedirect(route('admin.districts.index'));
        $this->assertSame('active', $district->fresh()->status);
        $this->assertCount(2, $district->fresh()->airports);
        $this->assertSame(['764020', '764021'], $district->fresh()->pins()->orderBy('pin')->pluck('pin')->all());
    }
}
