<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\State;
use App\Models\User;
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
