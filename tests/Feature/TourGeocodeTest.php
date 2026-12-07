<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\District;
use App\Models\State;
use App\Models\Tour;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class TourGeocodeTest extends TestCase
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

    private function lookupData(?string $villageLatitude = null): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);
        $village = Village::factory()->create([
            'name' => 'Gupteswar', 'state' => $state->name, 'district' => $district->name,
            'state_id' => $state->id, 'district_id' => $district->id,
            'latitude' => $villageLatitude, 'longitude' => $villageLatitude === null ? null : '82.1666042',
        ]);

        return ['name' => 'Gupteswar Temple', 'state_id' => $state->id, 'district_id' => $district->id, 'village_id' => $village->id];
    }

    public function test_add_and_edit_forms_offer_coordinate_lookup(): void
    {
        $this->signIn();
        $data = $this->lookupData('18.8234538');
        $this->get(route('admin.tours.create'))->assertOk()
            ->assertSee('Fetch coordinates')->assertSee('Village to use for coordinates')
            ->assertSee('data-latitude="18.8234538"', false)
            ->assertSee('data-longitude="82.1666042"', false);

        $tour = new Tour;
        $tour->fill([
            'name' => $data['name'], 'short_description' => 'Forest visit',
            'description' => 'A visit to the forest.', 'types' => ['Cultural'],
            'category_id' => Category::factory()->create(['name' => 'Service'])->id,
        ]);
        $tour->forceFill(['created_by' => User::query()->firstOrFail()->id])->save();
        $tour->villages()->sync([$data['village_id']]);
        $this->get(route('admin.tours.edit', $tour))->assertOk()->assertSee('Fetch coordinates');
    }

    public function test_lookup_requires_admin_and_matching_village(): void
    {
        $data = $this->lookupData();
        $this->get(route('admin.tours.geocode', $data))->assertRedirect(route('admin.login'));
        $this->signIn();
        Http::fake();
        $this->get(route('admin.tours.geocode', [...$data, 'village_id' => 99999]), ['Accept' => 'application/json'])->assertUnprocessable();
        Http::assertNothingSent();
    }

    public function test_exact_tour_match_returns_coordinates_for_autofill(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK', 'results' => [[
                'formatted_address' => 'Gupteswar Temple, Koraput, Odisha, India',
                'address_components' => [
                    ['long_name' => 'Gupteswar Temple'], ['long_name' => 'Koraput'],
                    ['long_name' => 'Odisha'], ['long_name' => 'India'],
                ],
                'geometry' => ['location' => ['lat' => 18.8234538, 'lng' => 82.1666042]],
            ]],
        ])]);

        $this->get(route('admin.tours.geocode', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('exact', true)->assertJsonPath('latitude', 18.8234538);
        Http::assertSent(fn ($request) => str_contains($request->url(), 'Gupteswar%20Temple') && str_contains($request->url(), 'Gupteswar'));
    }

    public function test_unverified_tour_uses_village_coordinates_only_as_map_center(): void
    {
        $this->signIn();
        $data = $this->lookupData('18.8234538');
        Http::fake(['maps.googleapis.com/*' => Http::response(['status' => 'ZERO_RESULTS', 'results' => []])]);

        $this->get(route('admin.tours.geocode', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('exact', false)->assertJsonPath('source', 'village')->assertJsonPath('latitude', 18.8234538);
    }

    public function test_unverified_tour_looks_up_village_when_master_has_no_coordinates(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::fake(['maps.googleapis.com/*' => Http::sequence()
            ->push(['status' => 'ZERO_RESULTS', 'results' => []])
            ->push([
                'status' => 'OK', 'results' => [[
                    'formatted_address' => 'Gupteswar, Odisha 764043, India',
                    'address_components' => [
                        ['long_name' => 'Gupteswar'], ['long_name' => 'Koraput'],
                        ['long_name' => 'Odisha'], ['long_name' => 'India'],
                    ],
                    'geometry' => ['location' => ['lat' => 18.8234538, 'lng' => 82.1666042]],
                ]],
            ])]);

        $this->get(route('admin.tours.geocode', $data), ['Accept' => 'application/json'])
            ->assertOk()->assertJsonPath('exact', false)->assertJsonPath('longitude', 82.1666042);
        Http::assertSentCount(2);
    }

    public function test_wrong_district_google_result_is_not_used(): void
    {
        $this->signIn();
        $data = $this->lookupData();
        Http::fake(['maps.googleapis.com/*' => Http::response([
            'status' => 'OK', 'results' => [[
                'formatted_address' => 'Gupteswar Temple, Another District, Odisha, India',
                'address_components' => [
                    ['long_name' => 'Gupteswar Temple'], ['long_name' => 'Another District'],
                    ['long_name' => 'Odisha'], ['long_name' => 'India'],
                ],
                'geometry' => ['location' => ['lat' => 18.8234538, 'lng' => 82.1666042]],
            ]],
        ])]);

        $this->get(route('admin.tours.geocode', $data), ['Accept' => 'application/json'])->assertNotFound();
    }
}
