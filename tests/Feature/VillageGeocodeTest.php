<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class VillageGeocodeTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        config()->set('services.google_maps.geocoding_key', 'test-key');
    }

    private function lookupData(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);

        return ['name' => 'Lake Village', 'state_id' => $state->id, 'district_id' => $district->id];
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    public function test_lookup_requires_admin_and_matching_district(): void
    {
        $data = $this->lookupData();
        $this->get(route('admin.villages.geocode', $data))->assertRedirect(route('admin.login'));

        $this->signIn();
        Http::fake();
        $this->get(route('admin.villages.geocode', [...$data, 'district_id' => 99999]), ['Accept' => 'application/json'])->assertUnprocessable();
        Http::assertNothingSent();
    }

    public function test_lookup_returns_coordinates_for_precise_matching_village(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'results' => [[
                'formatted_address' => 'Lake Village, Koraput, Odisha, India',
                'address_components' => [
                    ['long_name' => 'Lake Village'], ['long_name' => 'Koraput'],
                    ['long_name' => 'Odisha'], ['long_name' => 'India'],
                ],
                'geometry' => ['location' => ['lat' => 19.161232, 'lng' => 82.343855]],
            ]],
        ])]);

        $this->get(route('admin.villages.geocode', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('latitude', 19.161232)->assertJsonPath('longitude', 82.343855);
        Http::assertSent(fn ($request) => str_contains($request->url(), 'Lake%20Village') && str_contains($request->url(), 'Koraput'));
    }

    public function test_kotpad_matches_google_address_components_despite_different_formatted_name(): void
    {
        $this->signIn();
        $data = [...$this->lookupData(), 'name' => 'Kotpad'];
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'results' => [[
                'formatted_address' => 'Kotapad, Odisha 764058, India',
                'types' => ['locality', 'political'],
                'address_components' => [
                    ['long_name' => 'Kotapad', 'types' => ['locality']],
                    ['long_name' => 'Kotpad', 'types' => ['administrative_area_level_4']],
                    ['long_name' => 'Koraput', 'types' => ['administrative_area_level_3']],
                    ['long_name' => 'Odisha', 'types' => ['administrative_area_level_1']],
                    ['long_name' => 'India', 'types' => ['country']],
                ],
                'geometry' => ['location' => ['lat' => 19.1404296, 'lng' => 82.318057]],
            ]],
        ])]);

        $this->get(route('admin.villages.geocode', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('latitude', 19.1404296)->assertJsonPath('longitude', 82.318057);
    }

    public function test_unmapped_village_returns_nearby_center_without_assigning_village_coordinates(): void
    {
        $this->signIn();
        $data = [...$this->lookupData(), 'name' => 'Keramati Kenduguda'];
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'results' => [[
                'formatted_address' => 'Kundra - Jeypore Rd, Odisha 764002, India',
                'partial_match' => true,
                'address_components' => [
                    ['long_name' => 'Kundra - Jeypore Road'],
                    ['long_name' => 'Koraput'],
                    ['long_name' => 'Odisha'],
                    ['long_name' => 'India'],
                ],
                'geometry' => ['location' => ['lat' => 18.9233461, 'lng' => 82.4360075]],
            ]],
        ])]);

        $this->get(route('admin.villages.geocode', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('exact', false)
            ->assertJsonPath('latitude', 18.9233461);
    }

    public function test_map_image_requires_admin_and_valid_coordinates(): void
    {
        $query = ['latitude' => 18.9233461, 'longitude' => 82.4360075, 'zoom' => 13];
        $this->get(route('admin.villages.map', $query))->assertRedirect(route('admin.login'));

        $this->signIn();
        $this->get(route('admin.villages.map', [...$query, 'latitude' => 100]), ['Accept' => 'application/json'])->assertUnprocessable();

        Http::fake(['maps.googleapis.com/*' => Http::response('map-image', 200, ['Content-Type' => 'image/png'])]);
        $this->get(route('admin.villages.map', $query))->assertOk()->assertHeader('Content-Type', 'image/png')->assertSee('map-image');
        Http::assertSentCount(1);
    }

    public function test_map_picker_is_available_on_add_and_edit_forms(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        $this->get(route('admin.villages.create'))->assertOk()
            ->assertSee('id="village-map-open"', false)
            ->assertSee('data-center-url="'.route('admin.villages.map-center').'"', false)
            ->assertSee('id="village-map-picker"', false)
            ->assertSee('id="village-map-selection-status"', false);

        $village = Village::factory()->create(['state_id' => $data['state_id'], 'district_id' => $data['district_id']]);
        $this->get(route('admin.villages.edit', $village))->assertOk()->assertSee('id="village-map-open"', false);
    }

    public function test_map_center_requires_admin_and_matching_area(): void
    {
        $data = $this->lookupData();
        $this->get(route('admin.villages.map-center', $data))->assertRedirect(route('admin.login'));

        $this->signIn();
        Http::fake();
        $this->get(route('admin.villages.map-center', [...$data, 'district_id' => 99999]), ['Accept' => 'application/json'])->assertUnprocessable();
        Http::assertNothingSent();
    }

    public function test_map_centers_on_selected_taluka_when_village_name_is_unknown(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        $taluka = Taluka::query()->create(['name' => 'Baipariguda', 'state_id' => $data['state_id'], 'district_id' => $data['district_id']]);
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'results' => [[
                'address_components' => [
                    ['long_name' => 'Baipariguda'], ['long_name' => 'Koraput'],
                    ['long_name' => 'Odisha'], ['long_name' => 'India'],
                ],
                'geometry' => ['location' => ['lat' => 18.82, 'lng' => 82.17]],
            ]],
        ])]);

        $this->get(route('admin.villages.map-center', [
            'state_id' => $data['state_id'], 'district_id' => $data['district_id'], 'taluka_id' => $taluka->id,
        ]), ['Accept' => 'application/json'])->assertOk()
            ->assertJsonPath('latitude', 18.82)
            ->assertJsonPath('longitude', 82.17)
            ->assertJsonPath('source', 'area');
        Http::assertSent(fn ($request): bool => str_contains($request->url(), 'Baipariguda'));
    }

    public function test_map_uses_existing_district_village_when_area_lookup_has_no_result(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Village::factory()->create([
            'state_id' => $data['state_id'], 'district_id' => $data['district_id'],
            'latitude' => 18.9233461, 'longitude' => 82.4360075,
        ]);
        Http::fake(['maps.googleapis.com/*' => Http::response(['status' => 'ZERO_RESULTS', 'results' => []])]);

        $this->get(route('admin.villages.map-center', [
            'state_id' => $data['state_id'], 'district_id' => $data['district_id'],
        ]), ['Accept' => 'application/json'])->assertOk()
            ->assertJsonPath('source', 'nearby_village')
            ->assertJsonPath('latitude', 18.9233461)
            ->assertJsonPath('longitude', 82.4360075);
    }

    public function test_bargarh_district_suffix_is_accepted_without_weakening_state_matching(): void
    {
        $this->signIn();
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->create(['name' => 'Bargarh', 'state_id' => $state->id]);
        Http::preventStrayRequests();
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'results' => [[
                'address_components' => [['long_name' => 'Bargarh District'], ['long_name' => 'Odisha'], ['long_name' => 'India']],
                'geometry' => ['location' => ['lat' => 21.3, 'lng' => 83.6]],
            ]],
        ])]);
        $this->get(route('admin.villages.map-center', ['state_id' => $state->id, 'district_id' => $district->id]), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('source', 'area')->assertJsonPath('latitude', 21.3);
        Http::assertSentCount(1);
    }

    public function test_district_without_saved_coordinates_or_lookup_result_opens_a_state_overview(): void
    {
        $this->signIn();
        Http::preventStrayRequests();
        Http::fake(['maps.googleapis.com/*' => Http::response(['status' => 'ZERO_RESULTS', 'results' => []])]);
        foreach (['Odisha', 'Jharkhand'] as $stateName) {
            $state = State::query()->where('name', $stateName)->firstOrFail();
            $district = District::query()->create(['name' => $stateName === 'Odisha' ? 'Bargarh' : 'Test district', 'state_id' => $state->id]);
            $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'latitude' => null, 'longitude' => null]);
            $response = $this->get(route('admin.villages.map-center', ['state_id' => $state->id, 'district_id' => $district->id, 'village_id' => $village->id]), ['Accept' => 'application/json'])
                ->assertOk()->assertJsonPath('source', 'state_overview')->assertJsonPath('zoom', 7)->assertJsonPath('approximate', true);
            $this->assertStringContainsString($stateName, $response->json('message'));
            $this->assertNull($village->fresh()->latitude);
            $this->assertNull($village->fresh()->longitude);
        }
        Http::assertSentCount(2);
    }

    public function test_unavailable_or_wrong_state_lookup_still_allows_map_selection(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::preventStrayRequests();
        Http::fake(['maps.googleapis.com/*' => Http::sequence()
            ->push(['status' => 'REQUEST_DENIED', 'error_message' => 'provider configuration'])
            ->push(['status' => 'OK', 'results' => [[
                'address_components' => [['long_name' => 'Koraput'], ['long_name' => 'Jharkhand'], ['long_name' => 'India']],
                'geometry' => ['location' => ['lat' => 0, 'lng' => 0]],
            ]]])]);
        for ($attempt = 0; $attempt < 2; $attempt++) {
            $this->get(route('admin.villages.map-center', $data), ['Accept' => 'application/json'])
                ->assertOk()->assertJsonPath('source', 'state_overview')->assertJsonPath('latitude', 20.5)
                ->assertDontSee('provider configuration');
        }
        Http::assertSentCount(2);
    }

    public function test_lookup_rejects_wrong_area_match(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'results' => [[
                'formatted_address' => 'Lake Village, Another District, Odisha, India',
                'address_components' => [
                    ['long_name' => 'Lake Village'], ['long_name' => 'Another District'],
                    ['long_name' => 'Odisha'], ['long_name' => 'India'],
                ],
                'geometry' => ['location' => ['lat' => 19.161232, 'lng' => 82.343855]],
            ]],
        ])]);

        $this->get(route('admin.villages.geocode', $data), ['Accept' => 'application/json'])->assertNotFound();
    }
}
