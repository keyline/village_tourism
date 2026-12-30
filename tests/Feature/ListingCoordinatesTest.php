<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Attraction;
use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use App\Services\ContentModules;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request as ClientRequest;
use Illuminate\Support\Facades\Http;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class ListingCoordinatesTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    /** @return array{VillagerProfile, string, array<string, mixed>} */
    private function submission(string $module, string $stateName = 'Odisha'): array
    {
        $state = State::query()->where('name', $stateName)->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => $stateName, 'district' => 'Koraput']);
        $owner = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $category = Category::factory()->create(['name' => match ($module) {
            'events' => 'Event', 'accommodations' => 'Accommodation', 'tours', 'offerings' => 'Service', default => 'Product',
        }]);
        $data = ['latitude' => 19.1234567, 'longitude' => 82.7654321, 'name' => 'Community experience', 'state_id' => $state->id, 'district_id' => $district->id, 'village_ids' => [$village->id]];
        if ($module !== 'attractions') {
            $data['category_id'] = $category->id;
        }
        if ($module !== 'accommodations') {
            $data['description'] = 'Meet local makers and discover the heritage of our village.';
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $data['short_description'] = 'A community heritage experience';
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $data['types'] = [match ($module) {
                'tours' => 'Craft', 'attractions' => 'Natural Heritage', 'events' => 'Festival'
            }];
        }
        if ($module === 'tours') {
            $data['community_ids'] = [Community::query()->create(['name' => 'Community artisans'])->id];
        }
        if ($module === 'events') {
            $data += ['time_mode' => 'dates', 'from_date' => '2027-01-01', 'to_date' => '2027-01-03', 'email' => 'host@example.test'];
        }
        if ($module === 'accommodations') {
            $data += ['accommodation_type_id' => AccommodationType::query()->create(['name' => 'Homestay'])->id,
                'taluka_id' => Taluka::query()->create(['state_id' => $state->id, 'district_id' => $district->id, 'name' => 'Jeypore'])->id,
                'contact_numbers' => ['9876543210']];
        }
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $data['offering_type_ids'] = [OfferingType::query()->create(['name' => 'Handmade crafts'])->id];
        }
        if ($module === 'offerings') {
            $data += ['location_text' => 'Village community centre', 'link' => 'https://example.test/crafts'];
        }
        if ($module === 'local-businesses') {
            $data += ['contact_person' => 'Sita', 'contact_number' => '9876543210',
                'product_category_ids' => [ProductCategory::query()->create(['name' => 'Handloom'])->id]];
        }

        return [$owner, app(VillagerSession::class)->issue($owner->phone), $data];
    }

    public static function modulesAndStates(): array
    {
        $cases = [];
        foreach (array_keys(ContentModules::MODELS) as $module) {
            foreach (['Odisha', 'Jharkhand'] as $state) {
                $cases[$module.' '.$state] = [$module, $state];
            }
        }

        return $cases;
    }

    #[DataProvider('modulesAndStates')]
    public function test_individual_coordinates_round_trip_in_app_and_admin_without_changing_workflow(string $module, string $state): void
    {
        [$owner, $token, $data] = $this->submission($module, $state);
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()
            ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.values.latitude', '19.1234567')->json('data.id');
        $class = ContentModules::MODELS[$module];
        $record = $class::query()->findOrFail($id);
        $this->assertSame('82.7654321', $record->longitude);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$id)->assertNotFound();
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'version' => 1, 'latitude' => 0, 'longitude' => 0])
            ->assertOk()->assertJsonPath('data.status', 'pending')->assertJsonPath('data.version', 2)
            ->assertJsonPath('data.values.latitude', '0.0000000')->assertJsonPath('data.values.longitude', '0.0000000');
        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.preview.latitude', 0)->assertJsonPath('data.preview.longitude', 0);
        $other = VillagerProfile::factory()->create(['village_id' => $owner->village_id, 'approval_status' => 'approved']);
        $this->withToken(app(VillagerSession::class)->issue($other->phone))->putJson($path.'/'.$id, [...$data, 'version' => 2])->assertNotFound();
        $this->assertSame('0.0000000', $record->fresh()->latitude);
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->post(route('admin.'.$module.'.store'), [...$data, 'name' => 'Admin exact location'])->assertRedirect()->assertSessionHasNoErrors();
        $adminRecord = $class::query()->where('name', 'Admin exact location')->firstOrFail();
        $this->assertSame('approved', $adminRecord->status);
        $this->assertSame('19.1234567', $adminRecord->latitude);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$adminRecord->id)->assertOk()->assertJsonPath('data.latitude', 19.1234567)->assertJsonPath('data.longitude', 82.7654321);
        config()->set('services.google_maps.client_key', 'test-client-key');
        config()->set('services.google_maps.geocoding_key', 'test-server-only-key');
        $editPage = $this->get(route('admin.'.$module.'.edit', $adminRecord))->assertOk()->assertSee('name="latitude"', false)->assertSee('Confirm this location')->assertSee('class="listing-map-dialog"', false)->assertSee('admin-listing-location.js')->assertSee('data-maps-key="test-client-key"', false)->assertDontSee('test-server-only-key')->assertSee('data-map-canvas', false)
            ->assertSee('Search for a place')->assertSee('data-map-search-control', false)->assertSee('data-map-search-status', false)
            ->assertHeader('X-Frame-Options', 'DENY')->assertHeaderContains('Cache-Control', 'no-store')
            ->assertHeaderContains('Content-Security-Policy-Report-Only', 'https://maps.googleapis.com');
        if (getenv('SETU_CAPTURE_ADMIN') && $state === 'Odisha') {
            file_put_contents(sys_get_temp_dir().'/setu-listing-location-'.$module.'.html', $editPage->getContent());
        }
        $this->get(route('admin.'.$module.'.show', $adminRecord))->assertOk()->assertSee('19.1234567')->assertSee('View on map');
    }

    #[DataProvider('modulesAndStates')]
    public function test_coordinates_are_required_for_new_listings_and_invalid_edits_do_not_change_data(string $module, string $state): void
    {
        [$owner, $token, $data] = $this->submission($module, $state);
        $path = '/api/v1/villager/content/'.$module;
        $missing = $data;
        unset($missing['latitude'], $missing['longitude']);
        $this->withToken($token)->postJson($path, $missing)->assertUnprocessable()->assertJsonValidationErrors(['latitude', 'longitude']);
        $class = ContentModules::MODELS[$module];
        $this->assertSame(0, $class::query()->count());
        $id = $this->postJson($path, $data)->assertCreated()->json('data.id');
        foreach ([['latitude' => 91], ['longitude' => -181], ['latitude' => null], ['longitude' => 'NaN'], ['latitude' => []]] as $invalid) {
            $this->putJson($path.'/'.$id, [...$data, 'version' => 1, ...$invalid])->assertUnprocessable()->assertJsonValidationErrors(array_keys($invalid));
        }
        $record = $class::query()->findOrFail($id);
        $this->assertSame(1, $record->version);
        $this->assertSame('19.1234567', $record->latitude);
        $this->assertSame('82.7654321', $record->longitude);
        $this->putJson($path.'/'.$id, [...$missing, 'version' => 1])->assertOk();
        $this->assertSame('19.1234567', $record->fresh()->latitude);
        $this->assertSame('82.7654321', $record->fresh()->longitude);
    }

    public function test_legacy_listings_can_be_edited_without_inventing_exact_coordinates(): void
    {
        [$owner, $token, $data] = $this->submission('attractions');
        $id = $this->withToken($token)->postJson('/api/v1/villager/content/attractions', $data)->assertCreated()->json('data.id');
        $record = Attraction::query()->findOrFail($id);
        $record->forceFill(['latitude' => null, 'longitude' => null])->save();
        unset($data['latitude'], $data['longitude']);
        $this->putJson('/api/v1/villager/content/attractions/'.$id, [...$data, 'name' => 'Legacy listing edit', 'version' => 1])->assertOk()->assertJsonPath('data.values.latitude', null)->assertJsonPath('data.values.longitude', null);
        $this->assertSame('Legacy listing edit', $record->fresh()->name);
        $this->putJson('/api/v1/villager/content/attractions/'.$id, [...$data, 'version' => 2, 'latitude' => 19])->assertUnprocessable()->assertJsonValidationErrors('longitude');
    }

    public function test_map_endpoints_require_an_approved_owner_and_validate_before_outbound_requests(): void
    {
        Http::preventStrayRequests();
        $path = '/api/v1/villager/content-location/';
        $this->getJson($path.'map?latitude=19&longitude=82&zoom=15')->assertUnauthorized();
        [$owner, $token, $data] = $this->submission('attractions');
        $this->withToken($token)->getJson($path.'map?latitude=91&longitude=82&zoom=15')->assertUnprocessable();
        $this->getJson($path.'map?latitude=19&longitude=82&zoom=15&height=601')->assertUnprocessable()->assertJsonValidationErrors('height');
        $this->getJson($path.'center?state_id='.$data['state_id'].'&district_id=999999')->assertUnprocessable();
        $owner->forceFill(['approval_status' => 'pending'])->save();
        $this->getJson($path.'map?latitude=19&longitude=82&zoom=15')->assertForbidden();
        Http::assertNothingSent();
    }

    public function test_map_requests_keep_https_certificate_verification_enabled(): void
    {
        Http::preventStrayRequests();
        config()->set('services.google_maps.geocoding_key', 'test-map-secret');
        [$owner, $token] = $this->submission('attractions');
        Http::fake(['https://maps.googleapis.com/maps/api/staticmap*' => function (ClientRequest $request, array $options) {
            $this->assertTrue($options['verify']);
            if (PHP_OS_FAMILY === 'Windows' && defined('CURLSSLOPT_NATIVE_CA')) {
                $this->assertSame(CURLSSLOPT_NATIVE_CA, $options['curl'][CURLOPT_SSL_OPTIONS] & CURLSSLOPT_NATIVE_CA);
            }

            return Http::response('map bytes', 200, ['Content-Type' => 'image/png']);
        }]);
        $this->withToken($token)->getJson('/api/v1/villager/content-location/map?latitude=19.1&longitude=82.1&zoom=15')->assertOk();
        Http::assertSentCount(1);
    }

    public function test_admin_map_images_handle_provider_errors_without_exposing_configuration(): void
    {
        Http::preventStrayRequests();
        config()->set('services.google_maps.geocoding_key', 'test-map-secret');
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        Http::fake(['https://maps.googleapis.com/maps/api/staticmap*' => Http::sequence()
            ->push('map bytes', 200, ['Content-Type' => 'image/png'])
            ->push('provider denied test-map-secret', 403)
            ->push('not an image', 200, ['Content-Type' => 'text/plain'])]);
        $url = route('admin.villages.map', ['latitude' => 19.1, 'longitude' => 82.1, 'zoom' => 15]);
        $this->get($url, ['Accept' => 'application/json'])->assertOk()->assertHeader('Content-Type', 'image/png')->assertHeader('Cache-Control', 'no-store, private');
        $this->get($url, ['Accept' => 'application/json'])->assertStatus(502)->assertDontSee('test-map-secret')->assertDontSee('provider denied');
        $this->get($url, ['Accept' => 'application/json'])->assertStatus(502);
        config()->set('services.google_maps.geocoding_key', null);
        $this->get($url, ['Accept' => 'application/json'])->assertStatus(503);
        Http::assertSentCount(3);
    }

    public function test_map_proxy_keeps_keys_on_server_and_handles_upstream_failure(): void
    {
        $http = Http::class;
        $http::preventStrayRequests();
        config()->set('services.google_maps.geocoding_key', 'test-map-secret');
        [$owner, $token, $data] = $this->submission('attractions');
        $http::fake(['https://maps.googleapis.com/maps/api/staticmap*' => $http::sequence()->push('image bytes', 200, ['Content-Type' => 'image/png'])->push('portrait bytes', 200, ['Content-Type' => 'image/png'])->push('unavailable', 503)]);
        $this->withToken($token)->get('/api/v1/villager/content-location/map?latitude=19&longitude=82&zoom=15', ['Accept' => 'application/json'])->assertOk()->assertHeader('Cache-Control', 'no-store, private')->assertDontSee('test-map-secret');
        $http::assertSent(fn ($request): bool => $request['key'] === 'test-map-secret' && $request['size'] === '600x400');
        $this->getJson('/api/v1/villager/content-location/map?latitude=19&longitude=82&zoom=15&width=360&height=480')->assertOk()->assertContent('portrait bytes');
        $http::assertSent(fn ($request): bool => $request['size'] === '360x480');
        $this->getJson('/api/v1/villager/content-location/map?latitude=19&longitude=82&zoom=15')->assertStatus(502);
        config()->set('services.google_maps.geocoding_key', null);
        $this->getJson('/api/v1/villager/content-location/map?latitude=19&longitude=82&zoom=15')->assertStatus(503);
    }
}
