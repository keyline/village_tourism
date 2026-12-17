<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\Headquarter;
use App\Models\State;
use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class VillageHqDistanceTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        config()->set('services.google_maps.geocoding_key', 'test-key');
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    private function lookupData(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $headquarter = Headquarter::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);
        DB::table('district_headquarter')->insert(['district_id' => $district->id, 'headquarter_id' => $headquarter->id]);

        return [
            'headquarter_id' => $headquarter->id,
            'state_id' => $state->id,
            'district_id' => $district->id,
            'latitude' => 18.8234538,
            'longitude' => 82.1666042,
        ];
    }

    public function test_distance_lookup_requires_admin_and_valid_area(): void
    {
        $data = $this->lookupData();
        $this->get(route('admin.villages.hq-distance', $data))->assertRedirect(route('admin.login'));
        $this->signIn();
        Http::fake();
        $this->get(route('admin.villages.hq-distance', [...$data, 'latitude' => 99]), ['Accept' => 'application/json'])->assertUnprocessable();
        Http::assertNothingSent();
    }

    public function test_driving_distance_is_converted_from_meters_and_rounded_to_two_decimals(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'rows' => [['elements' => [['status' => 'OK', 'distance' => ['value' => 75966]]]]],
        ])]);

        $this->get(route('admin.villages.hq-distance', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('distance_km', 75.97);
        Http::assertSent(fn ($request) => str_contains($request->url(), 'distancematrix/json') && str_contains($request->url(), 'mode=driving'));
    }

    public function test_hq_selection_can_locate_village_and_calculate_distance_without_entered_coordinates(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        unset($data['latitude'], $data['longitude']);
        $data['name'] = 'Gupteswar';
        Http::fake(['maps.googleapis.com/*' => Http::sequence()
            ->push([
                'status' => 'OK', 'results' => [[
                    'formatted_address' => 'Gupteswar, Odisha 764043, India',
                    'address_components' => [
                        ['long_name' => 'Gupteswar'], ['long_name' => 'Koraput'],
                        ['long_name' => 'Odisha'], ['long_name' => 'India'],
                    ],
                    'geometry' => ['location' => ['lat' => 18.8234538, 'lng' => 82.1666042]],
                ]],
            ])
            ->push(['status' => 'OK', 'rows' => [['elements' => [['status' => 'OK', 'distance' => ['value' => 75966]]]]]])]);

        $this->get(route('admin.villages.hq-distance', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('distance_km', 75.97)
            ->assertJsonPath('latitude', 18.8234538)->assertJsonPath('longitude', 82.1666042);
        Http::assertSentCount(2);
    }

    public function test_partial_village_match_is_not_used_to_calculate_distance(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        unset($data['latitude'], $data['longitude']);
        $data['name'] = 'Keramati Kenduguda';
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK', 'results' => [[
                'formatted_address' => 'Kundra - Jeypore Rd, Odisha, India',
                'partial_match' => true,
                'address_components' => [
                    ['long_name' => 'Kundra - Jeypore Road'], ['long_name' => 'Koraput'],
                    ['long_name' => 'Odisha'], ['long_name' => 'India'],
                ],
                'geometry' => ['location' => ['lat' => 18.9233461, 'lng' => 82.4360075]],
            ]],
        ])]);

        $this->get(route('admin.villages.hq-distance', $data), ['Accept' => 'application/json'])->assertNotFound();
        Http::assertSentCount(1);
    }

    public function test_no_driving_route_leaves_distance_for_manual_entry(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK',
            'rows' => [['elements' => [['status' => 'ZERO_RESULTS']]]],
        ])]);

        $this->get(route('admin.villages.hq-distance', $data), ['Accept' => 'application/json'])->assertNotFound();
    }

    public function test_village_form_exposes_distance_lookup_for_add(): void
    {
        $this->signIn();
        $this->lookupData();

        $this->get(route('admin.villages.create'))->assertOk()
            ->assertSee('Distance from HQ (km)')
            ->assertSee('data-distance-url="'.route('admin.villages.hq-distance').'"', false);
    }
}
