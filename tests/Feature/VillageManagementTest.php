<?php

namespace Tests\Feature;

use App\Models\Airport;
use App\Models\Community;
use App\Models\District;
use App\Models\Headquarter;
use App\Models\RailStation;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Database\Seeders\CommunitySeeder;
use Database\Seeders\DistrictSeeder;
use Database\Seeders\HeadquarterSeeder;
use Database\Seeders\TalukaSeeder;
use Database\Seeders\TransportMasterSeeder;
use Database\Seeders\VillageMasterSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class VillageManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $this->seed(TransportMasterSeeder::class);
        $this->seed(HeadquarterSeeder::class);
        $this->seed(DistrictSeeder::class);
        $this->seed(TalukaSeeder::class);
    }

    private function signIn(): User
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    /** @return array<string, mixed> */
    private function villageData(string $name = 'Lake Village'): array
    {
        $district = District::where('name', 'Koraput')->firstOrFail();

        return [
            'name' => $name,
            'state_id' => $district->state_id,
            'district_id' => $district->id,
            'taluka_id' => Taluka::where('district_id', $district->id)->where('name', 'Kotpad')->value('id'),
            'location_type' => 'Village',
            'airport_ids' => [Airport::where('name', 'Jeypore Airport')->value('id')],
            'rail_station_ids' => [RailStation::where('name', 'Jeypore Railway Station')->value('id')],
            'headquarter_id' => Headquarter::where('name', 'Koraput')->value('id'),
            'latitude' => 19.161232,
            'longitude' => 82.343855,
        ];
    }

    public function test_village_routes_require_super_admin(): void
    {
        $village = Village::factory()->create();

        $this->get(route('admin.villages.index'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.villages.store'), ['name' => 'A'])->assertRedirect(route('admin.login'));
        $this->put(route('admin.villages.update', $village), ['version' => $village->fresh()->version, ...['name' => 'A']])->assertRedirect(route('admin.login'));
        $this->post(route('admin.villages.retire', $village))->assertRedirect(route('admin.login'));
        $this->post(route('admin.villages.enable', $village))->assertRedirect(route('admin.login'));
        $this->assertSame('active', $village->fresh()->status);
    }

    public function test_admin_can_add_search_edit_and_retire_a_village(): void
    {
        $admin = $this->signIn();
        $this->get(route('admin.dashboard'))->assertOk()->assertSee('aria-label="Admin sections"', false)->assertSee('aria-label="Mobile admin sections"', false)->assertSee('aria-current="page"', false);
        $this->get(route('admin.villages.create'))->assertOk()->assertSee('Select state')->assertSee('Koraput')->assertSee('Find in Google Maps');
        $this->post(route('admin.villages.store'), $this->villageData())->assertRedirect(route('admin.villages.index'));
        $village = Village::firstOrFail();

        $this->get(route('admin.villages.index', ['search' => 'Lake']))->assertOk()->assertSee('Lake Village')->assertSee('aria-label="Admin sections"', false)->assertSee('aria-label="Mobile admin sections"', false)->assertSee('Super Admin account');
        $this->get(route('admin.villages.index', ['search' => 'Missing']))->assertOk()->assertDontSee('Lake Village');
        $this->get(route('admin.villages.edit', $village))->assertOk()->assertSee('Lake Village');
        $this->put(route('admin.villages.update', $village), ['version' => $village->fresh()->version, ...$this->villageData('River Village')])->assertRedirect(route('admin.villages.index'));
        $this->post(route('admin.villages.retire', $village))->assertRedirect(route('admin.villages.index'));

        $this->assertDatabaseHas('villages', ['id' => $village->id, 'name' => 'River Village', 'status' => 'retired', 'retired_by' => $admin->id]);
        $this->assertNotNull($village->fresh()->retired_at);
        $this->post(route('admin.villages.retire', $village))->assertRedirect();
        $this->put(route('admin.villages.update', $village), ['version' => $village->fresh()->version, ...$this->villageData('Changed')])->assertStatus(409);
    }

    public function test_admin_can_enable_an_inactive_village_without_losing_its_details_or_disable_history(): void
    {
        Log::spy();
        $admin = $this->signIn();
        $village = Village::factory()->create([
            'name' => 'Lake Village', 'district' => 'Angul', 'state' => 'Odisha',
            'status' => 'retired', 'retired_at' => '2026-12-01 09:00:00', 'retired_by' => $admin->id,
        ]);
        $this->get(route('admin.villages.index'))->assertOk()->assertSee('Inactive')->assertSee('Enable village?')->assertDontSee('Retire village?');
        $this->get(route('admin.villages.edit', $village))->assertStatus(409);

        $this->post(route('admin.villages.enable', $village))
            ->assertRedirect(route('admin.villages.index'))->assertSessionHas('status', 'Village enabled.');

        $this->assertDatabaseHas('villages', [
            'id' => $village->id, 'status' => 'active', 'name' => 'Lake Village',
            'district' => 'Angul', 'state' => 'Odisha',
            'retired_at' => '2026-12-01 09:00:00', 'retired_by' => $admin->id,
        ]);
        Log::shouldHaveReceived('info')->once()->with('Village enabled.', ['village_id' => $village->id, 'admin_id' => $admin->id]);
        $this->get(route('admin.villages.index'))->assertOk()->assertSee('Disable village?')->assertSee('Edit Lake Village');
        $this->get(route('admin.villages.edit', $village))->assertOk();
        $this->post(route('admin.villages.enable', $village))->assertRedirect();
    }

    public function test_disabling_hides_a_village_and_enabling_restores_it_to_the_public_directory(): void
    {
        $this->signIn();
        $village = Village::factory()->create(['name' => 'Lake Village']);

        $this->post(route('admin.villages.retire', $village))
            ->assertRedirect(route('admin.villages.index'))->assertSessionHas('status', 'Village disabled.');
        $this->getJson(route('api.v1.villages.index'))->assertOk()->assertJsonCount(0, 'data');

        $this->post(route('admin.villages.enable', $village))->assertRedirect(route('admin.villages.index'));
        $this->getJson(route('api.v1.villages.index'))
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $village->id)->assertJsonPath('data.0.name', 'Lake Village');

        $this->post(route('admin.villages.retire', $village))->assertRedirect(route('admin.villages.index'));
        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'retired', 'name' => 'Lake Village']);
    }

    public function test_non_admin_cannot_enable_a_village(): void
    {
        $user = User::factory()->create(['role' => 'user', 'is_active' => true]);
        $village = Village::factory()->create(['status' => 'retired']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($user));

        $this->post(route('admin.villages.enable', $village))->assertRedirect(route('admin.login'));

        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'retired']);
    }

    public function test_status_actions_reject_unexpected_fields_without_changing_the_record(): void
    {
        $this->signIn();
        $village = Village::factory()->create(['status' => 'retired', 'name' => 'Lake Village']);

        $this->post(route('admin.villages.enable', $village), ['name' => 'Changed'])->assertStatus(422);

        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'retired', 'name' => 'Lake Village']);
        $village->forceFill(['status' => 'active'])->save();
        $this->post(route('admin.villages.retire', $village), ['status' => 'active'])->assertStatus(422);
        $this->assertSame('active', $village->fresh()->status);
    }

    public function test_village_validation_and_duplicate_area_are_enforced(): void
    {
        $this->signIn();
        $this->post(route('admin.villages.store'), [])->assertSessionHasErrors(['name', 'state_id', 'district_id', 'location_type']);
        $this->post(route('admin.villages.store'), $this->villageData('Lake'))->assertRedirect(route('admin.villages.index'));
        $this->post(route('admin.villages.store'), $this->villageData('Lake'))->assertSessionHasErrors('name');
        $this->post(route('admin.villages.store'), [...$this->villageData('Other'), 'status' => 'retired'])->assertStatus(422);
        $wrongDistrict = [...$this->villageData('Other'), 'district_id' => District::where('name', 'Mayurbhanj')->value('id')];
        $this->post(route('admin.villages.store'), $wrongDistrict)->assertSessionHasErrors('taluka_id');
        $otherStateHq = Headquarter::create(['name' => 'Other state HQ', 'state_id' => State::where('name', 'Jharkhand')->value('id')]);
        $this->post(route('admin.villages.store'), [...$this->villageData('Other'), 'headquarter_id' => $otherStateHq->id])->assertSessionHasErrors('headquarter_id');
        $this->post(route('admin.villages.store'), [...$this->villageData('Other'), 'latitude' => 95])->assertSessionHasErrors('latitude');
    }

    public function test_only_location_fields_are_required_for_create_and_update(): void
    {
        $this->signIn();
        $district = District::where('name', 'Koraput')->firstOrFail();
        $requiredFields = [
            'state_id' => $district->state_id,
            'district_id' => $district->id,
            'location_type' => 'Village',
            'name' => 'Optional details village',
        ];

        $this->post(route('admin.villages.store'), $requiredFields)->assertRedirect(route('admin.villages.index'));
        $village = Village::where('name', 'Optional details village')->firstOrFail();
        $this->assertNull($village->taluka_id);
        $this->assertSame(0, $village->airports()->count());
        $this->assertSame(0, $village->railStations()->count());

        $this->put(route('admin.villages.update', $village), ['version' => $village->fresh()->version, ...[...$requiredFields, 'name' => 'Updated village']])
            ->assertRedirect(route('admin.villages.index'));
        $this->assertSame('Updated village', $village->fresh()->name);
    }

    public function test_village_names_are_escaped_in_list(): void
    {
        $this->signIn();
        Village::factory()->create(['name' => '<script>alert(1)</script>']);

        $this->get(route('admin.villages.index'))->assertOk()->assertSee('&lt;script&gt;', false)->assertDontSee('<script>alert(1)</script>', false);
    }

    public function test_village_transport_links_and_coordinates_are_saved_and_editable(): void
    {
        $this->signIn();
        $this->post(route('admin.villages.store'), $this->villageData())->assertRedirect(route('admin.villages.index'));
        $village = Village::where('name', 'Lake Village')->firstOrFail();
        $this->assertSame(1, $village->airports()->count());
        $this->assertSame(1, $village->railStations()->count());
        $this->assertEqualsWithDelta(19.161232, (float) $village->latitude, 0.0000001);
        $this->get(route('admin.villages.edit', $village))->assertOk()->assertSee('Jeypore Airport')->assertSee('Jeypore Railway Station');

        $this->put(route('admin.villages.update', $village), ['version' => $village->fresh()->version, ...[...$this->villageData(), 'airport_ids' => [], 'rail_station_ids' => []]])
            ->assertRedirect(route('admin.villages.index'));
        $this->assertSame(0, $village->airports()->count());
        $this->assertSame(0, $village->railStations()->count());
    }

    public function test_zone_subzone_rows_seed_as_twelve_villages_once(): void
    {
        $this->seed(VillageMasterSeeder::class);
        $this->seed(VillageMasterSeeder::class);
        $this->assertDatabaseCount('villages', 12);
        $this->assertDatabaseHas('villages', ['name' => 'Kotpad', 'location_type' => 'Town', 'district' => 'Koraput']);
        $this->assertDatabaseHas('villages', ['name' => 'Salasahi', 'location_type' => 'Village', 'district' => 'Mayurbhanj']);
        $this->assertSame(2, Village::where('name', 'Kotpad')->firstOrFail()->railStations()->count());
    }

    public function test_community_dropdown_uses_active_master_records_and_saves_selection(): void
    {
        $this->signIn();
        $this->seed(CommunitySeeder::class);
        $selected = Community::where('name', 'Mirgan weavers')->firstOrFail();
        $inactive = Community::where('name', 'Bhatra performers')->firstOrFail();
        $inactive->forceFill(['status' => 'disabled'])->save();

        $this->get(route('admin.villages.create'))->assertOk()
            ->assertSee('name="community_id"', false)
            ->assertSee('Mirgan weavers')
            ->assertDontSee('<option value="'.$inactive->id.'">Bhatra performers</option>', false);

        $this->post(route('admin.villages.store'), [...$this->villageData(), 'community_id' => $inactive->id])
            ->assertSessionHasErrors('community_id');
        $this->post(route('admin.villages.store'), [...$this->villageData(), 'community_id' => $selected->id])
            ->assertRedirect(route('admin.villages.index'));
        $village = Village::where('name', 'Lake Village')->firstOrFail();
        $this->assertSame($selected->id, $village->community_id);
        $this->get(route('admin.villages.edit', $village))->assertOk()
            ->assertSee('value="'.$selected->id.'" selected', false);
    }
}
