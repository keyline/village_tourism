<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Airport;
use App\Models\AppContactSetting;
use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\RailStation;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\ContentModules;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class TouristCatalogTest extends TestCase
{
    use RefreshDatabase;

    private function village(string $name = 'Kotpad'): Village
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);

        return Village::factory()->create(['name' => $name, 'state_id' => $state->id, 'district_id' => $district->id, 'state' => $state->name, 'district' => $district->name]);
    }

    private function listing(string $module, Village $village, string $status = 'approved', string $name = 'Village experience'): Model
    {
        $class = ContentModules::MODELS[$module];
        $data = ['name' => $name, 'youtube_video_urls' => ['https://www.youtube.com/watch?v=dQw4w9WgXcQ']];
        if ($module !== 'attractions') {
            $data['category_id'] = Category::factory()->create()->id;
        }
        if ($module !== 'accommodations') {
            $data['description'] = 'Meet local artisans and explore heritage.';
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $data['short_description'] = 'Local craft experience';
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $data['types'] = ['Cultural'];
        }
        if ($module === 'events') {
            $data += ['time_mode' => 'dates', 'from_date' => '2027-02-01', 'to_date' => '2027-02-02', 'contact_number' => '9876543210', 'email' => 'public@example.test'];
        }
        if ($module === 'offerings') {
            $data += ['location_text' => 'Community centre'];
        }
        if ($module === 'local-businesses') {
            $data += ['contact_person' => 'Artisan', 'contact_number' => '9876543210'];
        }
        if ($module === 'accommodations') {
            $data += ['accommodation_type_id' => AccommodationType::query()->firstOrCreate(['name' => 'Homestay'])->id,
                'taluka_id' => Taluka::query()->firstOrCreate(['name' => 'Jeypore', 'state_id' => $village->state_id, 'district_id' => $village->district_id])->id];
        }
        $record = new $class;
        $record->fill($data);
        $record->forceFill(['status' => $status, 'created_by' => User::factory()->create()->id])->save();
        $record->villages()->attach($village);
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $record->offeringTypes()->attach(OfferingType::query()->firstOrCreate(['name' => 'Handloom'])->id);
        }
        if ($module === 'local-businesses') {
            $record->productCategories()->attach(ProductCategory::query()->firstOrCreate(['name' => 'Baskets'])->id);
        }

        return $record;
    }

    /** @return list<array{string}> */
    public static function nearbyModules(): array
    {
        return self::modules();
    }

    #[DataProvider('nearbyModules')]
    public function test_nearby_results_use_listing_coordinates_and_preserve_publication_area_and_pagination(string $module): void
    {
        $village = $this->village();
        $expected = [];
        foreach (range(12, 1) as $index) {
            $record = $this->listing($module, $village, name: 'Place '.$index);
            $record->forceFill(['latitude' => $index / 100, 'longitude' => 0])->save();
            $expected[$index] = $record->id;
        }
        ksort($expected);
        $expected = array_values($expected);
        $legacy = $this->listing($module, $village, name: 'Legacy without coordinates');
        $this->listing($module, $village, 'pending')->forceFill(['latitude' => 0, 'longitude' => 0])->save();
        $this->listing($module, $village)->forceFill(['latitude' => .5, 'longitude' => 0])->save();
        $this->listing($module, $village)->forceFill(['latitude' => 91, 'longitude' => 0])->save();
        $this->listing($module, $village)->forceFill(['latitude' => 0, 'longitude' => null])->save();
        $inactive = $this->village('Inactive');
        $inactive->forceFill(['status' => 'inactive'])->save();
        $this->listing($module, $inactive)->forceFill(['latitude' => 0, 'longitude' => 0])->save();
        $state = State::query()->where('name', 'Jharkhand')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Test district']);
        $outside = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => $state->name, 'district' => $district->name]);
        $this->listing($module, $outside)->forceFill(['latitude' => 0, 'longitude' => 0])->save();
        $filters = ['module' => $module, 'sort' => 'nearest', 'latitude' => 0, 'longitude' => 0, 'radius_km' => 50, 'state_id' => $village->state_id];
        $first = $this->getJson('/api/v1/tourist/listings?'.http_build_query($filters))->assertOk()->assertJsonPath('meta.total', 12);
        $this->assertSame(array_slice($expected, 0, 10), $first->json('data.*.id'));
        $first->assertJsonPath('data.0.distance_km', 1.1);
        $second = $this->getJson('/api/v1/tourist/listings?'.http_build_query([...$filters, 'page' => 2]))->assertOk();
        $this->assertSame(array_slice($expected, 10), $second->json('data.*.id'));
        $regular = $this->getJson('/api/v1/tourist/listings?'.http_build_query(['module' => $module, 'q' => 'Legacy']))->assertOk();
        $regular->assertJsonPath('data.0.id', $legacy->id)->assertJsonMissingPath('data.0.distance_km');
    }

    public function test_nearby_distance_handles_zero_identical_points_and_stable_ties(): void
    {
        $village = $this->village();
        $first = $this->listing('attractions', $village);
        $second = $this->listing('attractions', $village);
        foreach ([$first, $second] as $record) {
            $record->forceFill(['latitude' => 0, 'longitude' => 0])->save();
        }
        $response = $this->getJson('/api/v1/tourist/listings?module=attractions&sort=nearest&latitude=0&longitude=0&radius_km=1')->assertOk();
        $this->assertSame([$first->id, $second->id], $response->json('data.*.id'));
        $this->assertEquals([0, 0], $response->json('data.*.distance_km'));
        $this->getJson('/api/v1/tourist/listings?module=attractions&sort=nearest&latitude=90&longitude=180&radius_km=100')->assertOk()->assertJsonCount(0, 'data');
    }

    /** @return array<string, array{float, float, float, float, float}> */
    public static function nearbyGeographicPoints(): array
    {
        return [
            'local latitude' => [23.6, 85.3, 23.61, 85.3, 1.1],
            'date line' => [0.0, 179.99, 0.0, -179.99, 2.2],
            'southern hemisphere' => [-20.0, 140.0, -20.01, 140.0, 1.1],
            'north pole' => [90.0, 180.0, 90.0, -180.0, 0.0],
        ];
    }

    #[DataProvider('nearbyGeographicPoints')]
    public function test_nearby_distance_supports_geographic_boundaries(float $latitude, float $longitude, float $listingLatitude, float $listingLongitude, float $distance): void
    {
        $record = $this->listing('attractions', $this->village());
        $record->forceFill(['latitude' => $listingLatitude, 'longitude' => $listingLongitude])->save();
        $response = $this->getJson('/api/v1/tourist/listings?'.http_build_query([
            'module' => 'attractions', 'sort' => 'nearest', 'latitude' => $latitude, 'longitude' => $longitude, 'radius_km' => 3,
        ]))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $record->id);
        $this->assertEquals($distance, $response->json('data.0.distance_km'));
    }

    #[DataProvider('exploreTabs')]
    public function test_nearby_explore_tabs_filter_before_pagination_and_keep_distances(string $tab, array $modules): void
    {
        $village = $this->village();
        foreach ($modules as $module) {
            foreach (range(1, 7) as $index) {
                $this->listing($module, $village, name: 'Near '.$index)->forceFill(['latitude' => $index / 100, 'longitude' => 0])->save();
            }
            $this->listing($module, $village, name: 'Outside radius')->forceFill(['latitude' => 2, 'longitude' => 0])->save();
            $this->listing($module, $village, 'pending')->forceFill(['latitude' => 0, 'longitude' => 0])->save();
            $this->listing($module, $village, name: 'Missing coordinates');
        }
        $this->listing('attractions', $village)->forceFill(['latitude' => 0, 'longitude' => 0])->save();
        $filters = ['explore_tab' => $tab, 'sort' => 'nearest', 'latitude' => 0, 'longitude' => 0, 'radius_km' => 50, 'state_id' => $village->state_id];
        $response = $this->getJson('/api/v1/tourist/listings?'.http_build_query($filters))->assertOk()->assertJsonPath('meta.total', count($modules) * 7);
        $rows = $response->json('data');
        if ($tab === 'experience') {
            $response->assertJsonPath('data.0.module', 'tours')->assertJsonPath('data.1.module', 'local-businesses');
            $next = $this->getJson('/api/v1/tourist/listings?'.http_build_query([...$filters, 'page' => 2]))->assertOk()->assertJsonCount(4, 'data');
            $rows = [...$rows, ...$next->json('data')];
        }
        $keys = array_map(fn (array $row): string => $row['module'].':'.$row['id'], $rows);
        $this->assertCount(count($keys), array_unique($keys));
        foreach ($modules as $module) {
            $distances = array_values(array_map(fn (array $row): float => $row['distance_km'], array_filter($rows, fn (array $row): bool => $row['module'] === $module)));
            $this->assertEquals([1.1, 2.2, 3.3, 4.4, 5.6, 6.7, 7.8], $distances);
        }
    }

    public function test_nearby_name_sort_keeps_the_radius_and_all_modules_can_be_searched_together(): void
    {
        $village = $this->village();
        $z = $this->listing('attractions', $village, name: 'Z near')->forceFill(['latitude' => .01, 'longitude' => 0]);
        $z->save();
        $a = $this->listing('attractions', $village, name: 'A near')->forceFill(['latitude' => .02, 'longitude' => 0]);
        $a->save();
        $this->listing('attractions', $village, name: 'A far')->forceFill(['latitude' => 1, 'longitude' => 0])->save();
        foreach (['offerings', 'tours', 'events', 'local-businesses', 'accommodations'] as $module) {
            $this->listing($module, $village)->forceFill(['latitude' => .03, 'longitude' => 0])->save();
        }
        $point = ['latitude' => 0, 'longitude' => 0, 'radius_km' => 50];
        $response = $this->getJson('/api/v1/tourist/listings?'.http_build_query([...$point, 'sort' => 'name', 'module' => 'attractions']))->assertOk()->assertJsonPath('meta.total', 2);
        $this->assertSame([$a->id, $z->id], $response->json('data.*.id'));
        $this->assertEquals([2.2, 1.1], $response->json('data.*.distance_km'));
        $all = $this->getJson('/api/v1/tourist/listings?'.http_build_query([...$point, 'sort' => 'nearest']))->assertOk()->assertJsonPath('meta.total', 7);
        $this->assertCount(6, array_unique($all->json('data.*.module')));
    }

    /** @return array<string, array{array<string, mixed>, list<string>}> */
    public static function invalidNearbyFilters(): array
    {
        return [
            'missing point' => [['sort' => 'nearest', 'module' => 'attractions'], ['latitude', 'longitude', 'radius_km']],
            'partial point' => [['sort' => 'nearest', 'module' => 'attractions', 'latitude' => 0, 'radius_km' => 50], ['longitude']],
            'out of range' => [['sort' => 'nearest', 'module' => 'offerings', 'latitude' => 91, 'longitude' => -181, 'radius_km' => 101], ['latitude', 'longitude', 'radius_km']],
            'zero radius' => [['sort' => 'nearest', 'module' => 'offerings', 'latitude' => 0, 'longitude' => 0, 'radius_km' => 0], ['radius_km']],
            'injection' => [['sort' => 'nearest', 'module' => 'attractions', 'latitude' => '0 OR 1=1', 'longitude' => 'NaN', 'radius_km' => 50], ['latitude', 'longitude']],
            'unsupported module' => [['sort' => 'nearest', 'module' => 'invalid', 'latitude' => 0, 'longitude' => 0, 'radius_km' => 50], ['module']],
            'incomplete name sort point' => [['sort' => 'name', 'latitude' => 0], ['longitude', 'radius_km']],
            'point without explicit sort' => [['latitude' => 0, 'longitude' => 0, 'radius_km' => 50], ['sort']],
        ];
    }

    #[DataProvider('invalidNearbyFilters')]
    public function test_invalid_nearby_filters_return_422(array $filters, array $fields): void
    {
        $this->getJson('/api/v1/tourist/listings?'.http_build_query($filters))->assertUnprocessable()->assertJsonValidationErrors($fields);
    }

    /** @return list<array{string}> */
    public static function modules(): array
    {
        return array_map(fn (string $module): array => [$module], array_keys(ContentModules::MODELS));
    }

    #[DataProvider('modules')]
    public function test_only_approved_records_and_their_photos_are_public_for_every_module(string $module): void
    {
        Storage::fake('local');
        $village = $this->village();
        $record = $this->listing($module, $village);
        $photo = $record->photos()->create(['path' => 'private/full.jpg', 'thumbnail_path' => 'private/thumb.jpg', 'mime_type' => 'image/jpeg', 'description' => 'Village craft']);
        Storage::disk('local')->put('private/full.jpg', 'full-image');
        Storage::disk('local')->put('private/thumb.jpg', 'thumbnail');
        $path = '/api/v1/tourist/listings/'.$module.'/'.$record->id;
        foreach (['pending', 'deapproved', 'deactivated'] as $status) {
            $hidden = $this->listing($module, $village, $status);
            $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$hidden->id)->assertNotFound();
            $this->get('/api/v1/tourist/listings/'.$module.'/'.$hidden->id.'/photos/'.$photo->id)->assertNotFound();
        }
        $this->getJson('/api/v1/tourist/listings?module='.$module)->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $record->id)
            ->assertJsonMissingPath('data.0.created_by')->assertJsonMissingPath('data.0.version');
        $detail = $this->getJson($path)->assertOk()->assertJsonPath('data.state.name', 'Odisha')->assertJsonPath('data.villages.0.name', 'Kotpad')
            ->assertJsonPath('data.photos.0.description', 'Village craft')->assertJsonMissingPath('data.photos.0.path');
        $this->get($detail->json('data.photos.0.url'))->assertOk()->assertHeader('X-Content-Type-Options', 'nosniff')->assertStreamedContent('full-image');
        $this->get($detail->json('data.photos.0.thumbnail_url'))->assertOk()->assertStreamedContent('thumbnail');
        $other = $this->listing($module, $village);
        $this->get('/api/v1/tourist/listings/'.$module.'/'.$other->id.'/photos/'.$photo->id)->assertNotFound();
        $record->forceFill(['status' => 'deactivated'])->save();
        $this->getJson($path)->assertNotFound();
        $this->get($detail->json('data.photos.0.url'))->assertNotFound();
    }

    #[DataProvider('modules')]
    public function test_listing_locations_expose_saved_coordinates_and_keep_missing_coordinates_empty(string $module): void
    {
        $village = $this->village();
        $village->forceFill(['latitude' => 18.9174, 'longitude' => 82.3251])->save();
        $other = $this->village('Second village');
        $other->forceFill(['latitude' => null, 'longitude' => null])->save();
        $hidden = $this->village('Inactive village');
        $hidden->forceFill(['status' => 'inactive', 'latitude' => 19.5, 'longitude' => 83.5])->save();
        $record = $this->listing($module, $village);
        $record->villages()->attach([$other->id, $hidden->id]);
        foreach (['/api/v1/tourist/listings/'.$module.'/'.$record->id, '/api/v1/tourist/listings?module='.$module] as $path) {
            $response = $this->getJson($path)->assertOk();
            $data = $response->json(str_contains($path, '?') ? 'data.0.villages' : 'data.villages');
            $locations = collect($data)->keyBy('id');
            $this->assertCount(2, $locations);
            $this->assertSame(18.9174, $locations[$village->id]['latitude']);
            $this->assertSame(82.3251, $locations[$village->id]['longitude']);
            $this->assertSame('Koraput', $locations[$village->id]['district']);
            $this->assertSame('Odisha', $locations[$village->id]['state']);
            $this->assertNull($locations[$other->id]['latitude']);
            $this->assertNull($locations[$other->id]['longitude']);
            $this->assertFalse($locations->has($hidden->id));
        }
    }

    public function test_combined_feed_paginates_without_colliding_ids_and_filters_by_module_keyword_and_location(): void
    {
        $village = $this->village();
        foreach (array_keys(ContentModules::MODELS) as $module) {
            $this->listing($module, $village);
        }
        $this->getJson('/api/v1/tourist/listings')->assertOk()->assertJsonCount(6, 'data')->assertJsonPath('meta.total', 6);
        $this->getJson('/api/v1/tourist/listings?q=Kotpad%20handloom&module=local-businesses&village_id='.$village->id)->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/tourist/listings?q=%27%20OR%201%3D1')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/tourist/listings?q=%25')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/tourist/listings?state_id='.$village->state_id.'&district_id=99999')->assertOk()->assertJsonCount(0, 'data');
        $another = $this->village('Another village');
        $this->getJson('/api/v1/tourist/listings?village_id='.$another->id)->assertOk()->assertJsonCount(0, 'data');
        for ($index = 0; $index < 17; $index++) {
            $this->listing('tours', $village, name: 'Trail '.str_pad((string) $index, 2, '0', STR_PAD_LEFT));
        }
        $first = $this->getJson('/api/v1/tourist/listings?sort=name')->assertOk()->assertJsonCount(10, 'data')->assertJsonPath('meta.total', 23)->assertJsonPath('meta.last_page', 3);
        $second = $this->getJson('/api/v1/tourist/listings?sort=name&page=2')->assertOk()->assertJsonCount(10, 'data');
        $third = $this->getJson('/api/v1/tourist/listings?sort=name&page=3')->assertOk()->assertJsonCount(3, 'data');
        $keys = array_map(fn ($row) => $row['module'].':'.$row['id'], [...$first->json('data'), ...$second->json('data'), ...$third->json('data')]);
        $this->assertCount(23, array_unique($keys));
    }

    public function test_inactive_locations_hide_records_and_accommodation_can_use_a_taluka_without_a_village(): void
    {
        $village = $this->village();
        $tour = $this->listing('tours', $village);
        $stay = $this->listing('accommodations', $village);
        $stay->villages()->detach();
        $path = '/api/v1/tourist/listings/accommodations/'.$stay->id;
        $this->getJson($path)->assertOk()->assertJsonCount(0, 'data.villages')->assertJsonPath('data.details.Taluka/Block', 'Jeypore');
        $this->getJson('/api/v1/tourist/listings?module=accommodations&district_id='.$village->district_id)->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/tourist/listings?module=accommodations&village_id='.$village->id)->assertOk()->assertJsonCount(0, 'data');
        $village->forceFill(['status' => 'inactive'])->save();
        $this->getJson('/api/v1/tourist/listings/tours/'.$tour->id)->assertNotFound();
        $this->getJson($path)->assertOk();
        District::query()->whereKey($village->district_id)->update(['status' => 'inactive']);
        $this->getJson($path)->assertNotFound();
        $this->getJson('/api/v1/tourist/listings')->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_public_responses_handle_optional_media_and_rich_text_without_exposing_private_fields(): void
    {
        $business = $this->listing('local-businesses', $this->village());
        $business->update(['description' => '<p>Handmade <strong>baskets</strong></p><p>Made locally.</p>', 'youtube_video_urls' => []]);
        $this->getJson('/api/v1/tourist/listings/local-businesses/'.$business->id)->assertOk()
            ->assertJsonPath('data.description', "Handmade baskets\nMade locally.")
            ->assertJsonPath('data.details.Product categories', 'Baskets')
            ->assertJsonCount(0, 'data.photos')->assertJsonCount(0, 'data.youtube_video_urls')
            ->assertJsonMissingPath('data.reviewed_by')->assertJsonMissingPath('data.created_by')->assertJsonMissingPath('data.category_id');
    }

    public function test_photo_urls_preserve_a_subdirectory_installation_path(): void
    {
        $record = $this->listing('tours', $this->village());
        $photo = $record->photos()->create(['path' => 'private/full.jpg', 'thumbnail_path' => 'private/thumb.jpg', 'mime_type' => 'image/jpeg']);
        URL::forceRootUrl('http://localhost/village_tourism');
        $this->getJson('http://localhost/api/v1/tourist/listings/tours/'.$record->id)->assertOk()
            ->assertJsonPath('data.photos.0.thumbnail_url', '/village_tourism/api/v1/tourist/listings/tours/'.$record->id.'/photos/'.$photo->id);
    }

    public function test_invalid_filters_and_unknown_modules_are_rejected(): void
    {
        $this->getJson('/api/v1/tourist/listings?module=users&sort=password&page=-1&state_id=x&q='.str_repeat('a', 121))
            ->assertUnprocessable()->assertJsonValidationErrors(['module', 'sort', 'page', 'state_id', 'q']);
        $this->getJson('/api/v1/tourist/listings/users/1')->assertNotFound();
    }

    #[DataProvider('modules')]
    public function test_category_filter_matches_assigned_types_without_exposing_pending_listings(string $module): void
    {
        $village = $this->village();
        $matching = $this->listing($module, $village);
        $category = match ($module) {
            'accommodations' => 'Homestay',
            'offerings', 'local-businesses' => 'Handloom',
            default => 'Cultural',
        };
        $this->listing($module, $village, 'pending');
        $other = $this->listing($module, $village);
        $other->update(['name' => $category.' experience']);
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $other->update(['types' => [$category.' festival']]);
        } elseif ($module === 'accommodations') {
            $other->update(['accommodation_type_id' => AccommodationType::query()->firstOrCreate(['name' => 'Guest House'])->id]);
        } else {
            $other->offeringTypes()->sync(OfferingType::query()->firstOrCreate(['name' => 'Other craft'])->id);
        }

        $this->getJson('/api/v1/tourist/listings?'.http_build_query([
            'module' => $module, 'category' => $category, 'village_id' => $village->id,
        ]))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $matching->id);
        $this->getJson('/api/v1/tourist/listings?'.http_build_query([
            'module' => $module, 'category' => $category, 'q' => 'unmatched search',
        ]))->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_category_filter_validates_shape_and_treats_search_syntax_as_a_literal(): void
    {
        $village = $this->village();
        $this->listing('events', $village);
        foreach ([['Festival'], str_repeat('x', 151)] as $category) {
            $this->getJson('/api/v1/tourist/listings?'.http_build_query(['category' => $category]))
                ->assertUnprocessable()->assertJsonValidationErrors('category');
        }
        foreach (["Cultural%' OR 1=1 --", 'Unknown category', 'Cultur'] as $category) {
            $this->getJson('/api/v1/tourist/listings?'.http_build_query(['category' => $category]))
                ->assertOk()->assertJsonCount(0, 'data');
        }
    }

    public function test_category_named_zero_is_filtered_instead_of_ignored(): void
    {
        $village = $this->village();
        $matching = $this->listing('events', $village);
        $matching->update(['types' => ['0']]);
        $this->listing('events', $village);
        $this->getJson('/api/v1/tourist/listings?module=events&category=0')
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $matching->id);
    }

    public function test_community_filters_assigned_tours_and_preserves_public_visibility_and_other_filters(): void
    {
        $village = $this->village();
        $community = Community::factory()->create(['name' => 'Weavers, makers & performers']);
        $matching = $this->listing('tours', $village);
        $matching->communities()->attach($community);
        foreach (['pending', 'deapproved', 'deactivated'] as $status) {
            $this->listing('tours', $village, $status)->communities()->attach($community);
        }
        $other = $this->listing('tours', $village, name: $community->name);
        $other->communities()->attach(Community::factory()->create(['name' => $community->name.' collective']));
        $this->listing('events', $village, name: $community->name);
        $filters = ['community' => $community->name, 'village_id' => $village->id, 'category' => 'Cultural'];
        $this->getJson('/api/v1/tourist/listings?'.http_build_query($filters))
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $matching->id)
            ->assertJsonPath('data.0.module', 'tours')->assertJsonPath('data.0.communities', [$community->name]);
        $this->getJson('/api/v1/tourist/listings/tours/'.$matching->id)
            ->assertOk()->assertJsonPath('data.communities', [$community->name])
            ->assertJsonPath('data.details.Communities', $community->name);
        foreach ([['module' => 'events'], ['category' => 'Natural'], ['q' => 'unmatched'], ['village_id' => $this->village('Elsewhere')->id]] as $extra) {
            $this->getJson('/api/v1/tourist/listings?'.http_build_query([...$filters, ...$extra]))
                ->assertOk()->assertJsonCount(0, 'data');
        }
        $village->forceFill(['status' => 'inactive'])->save();
        $this->getJson('/api/v1/tourist/listings?'.http_build_query($filters))->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_community_filter_validates_input_and_matches_literal_names_including_zero(): void
    {
        $village = $this->village();
        $matching = $this->listing('tours', $village);
        $matching->communities()->attach(Community::factory()->create(['name' => '0']));
        $this->listing('tours', $village);
        $this->getJson('/api/v1/tourist/listings?community=0')->assertOk()
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $matching->id);
        foreach ([['Weavers'], str_repeat('x', 151)] as $community) {
            $this->getJson('/api/v1/tourist/listings?'.http_build_query(['community' => $community]))
                ->assertUnprocessable()->assertJsonValidationErrors('community');
        }
        foreach (["0%' OR 1=1 --", 'Unknown', '00'] as $community) {
            $this->getJson('/api/v1/tourist/listings?'.http_build_query(['community' => $community]))
                ->assertOk()->assertJsonCount(0, 'data');
        }
    }

    #[DataProvider('modules')]
    public function test_missing_listing_phone_contacts_use_only_eligible_assigned_villagers(string $module): void
    {
        $village = $this->village();
        $record = $this->listing($module, $village);
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $record->forceFill(['created_by' => $admin->id])->save();
        if (in_array($module, ['events', 'local-businesses'], true)) {
            $record->forceFill(['contact_number' => ' '])->save();
        }
        $first = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved', 'phone' => '9876543210']);
        $second = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved', 'phone' => '9876543211']);
        $pending = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'pending']);
        $rejected = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'rejected']);
        $inactive = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $inactive->user->forceFill(['is_active' => false])->save();
        $deleted = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $deleted->delete();
        $wrongRole = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $wrongRole->user->forceFill(['role' => 'tourist'])->save();
        VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $record->villagers()->attach([$first->id, $second->id, $pending->id, $rejected->id, $inactive->id, $deleted->id, $wrongRole->id]);

        foreach (['/api/v1/tourist/listings/'.$module.'/'.$record->id => 'data', '/api/v1/tourist/listings?module='.$module => 'data.0'] as $path => $key) {
            $this->getJson($path)->assertOk()->assertJsonPath($key.'.contact_numbers', ['9876543210', '9876543211']);
        }

        $admin->forceFill(['is_active' => false])->save();
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()->assertJsonPath('data.contact_numbers', []);
        $admin->forceFill(['is_active' => true])->save();
        $record->villagers()->detach([$first->id, $second->id]);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()->assertJsonPath('data.contact_numbers', []);
    }

    public function test_villager_owned_listing_phone_contacts_use_the_approved_owner(): void
    {
        $village = $this->village();
        $owner = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved', 'phone' => '9876543210']);
        $other = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved', 'phone' => '9876543211']);
        $record = $this->listing('tours', $village);
        $record->forceFill(['created_by' => $owner->user_id])->save();
        $record->villagers()->attach([$owner->id, $other->id]);
        $path = '/api/v1/tourist/listings/tours/'.$record->id;

        $this->getJson($path)->assertOk()->assertJsonPath('data.contact_numbers', ['9876543210']);
        $owner->forceFill(['approval_status' => 'pending'])->save();
        $this->getJson($path)->assertOk()->assertJsonPath('data.contact_numbers', []);
    }

    /** @return array<string, array{string}> */
    public static function listingContactModules(): array
    {
        return ['events' => ['events'], 'accommodations' => ['accommodations'], 'local-businesses' => ['local-businesses']];
    }

    #[DataProvider('listingContactModules')]
    public function test_saved_listing_phone_contacts_take_precedence_over_assigned_villagers(string $module): void
    {
        $village = $this->village();
        $record = $this->listing($module, $village);
        $record->forceFill(['created_by' => User::factory()->create(['role' => 'super_admin'])->id])->save();
        $host = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved', 'phone' => '9876543211']);
        $record->villagers()->attach($host);
        if ($module === 'accommodations') {
            $record->contacts()->create(['number' => '9876543210']);
        }

        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()->assertJsonPath('data.contact_numbers', ['9876543210']);
    }

    public function test_discovery_exclusion_preserves_totals_pages_and_explicit_attraction_access(): void
    {
        $village = $this->village();
        for ($index = 0; $index < 22; $index++) {
            $this->listing('tours', $village);
        }
        for ($index = 0; $index < 3; $index++) {
            $this->listing('attractions', $village);
        }
        $path = '/api/v1/tourist/listings?exclude_module=attractions&village_id='.$village->id;
        $first = $this->getJson($path)->assertOk()->assertJsonCount(10, 'data')
            ->assertJsonPath('meta.total', 22)->assertJsonPath('meta.last_page', 3);
        $second = $this->getJson($path.'&page=2')->assertOk()->assertJsonCount(10, 'data')->assertJsonPath('meta.total', 22);
        $third = $this->getJson($path.'&page=3')->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('meta.total', 22);
        $this->assertSame(['tours'], collect([...$first->json('data'), ...$second->json('data'), ...$third->json('data')])->pluck('module')->unique()->values()->all());
        $this->getJson('/api/v1/tourist/listings')->assertOk()->assertJsonPath('meta.total', 25);
        $this->getJson('/api/v1/tourist/listings?module=attractions&exclude_module=attractions')
            ->assertOk()->assertJsonCount(3, 'data')->assertJsonPath('meta.total', 3);
        $this->getJson('/api/v1/tourist/listings?exclude_module=unknown')->assertUnprocessable()->assertJsonValidationErrors('exclude_module');
    }

    /** @return array<string, array{string, list<string>}> */
    public static function exploreTabs(): array
    {
        return ['experience' => ['experience', ['tours', 'local-businesses']],
            'accommodation' => ['accommodation', ['accommodations']], 'events' => ['events', ['events']]];
    }

    #[DataProvider('exploreTabs')]
    public function test_explore_tabs_filter_before_pagination_and_keep_the_area_and_search(string $tab, array $expectedModules): void
    {
        $village = $this->village();
        foreach (array_keys(ContentModules::MODELS) as $module) {
            $this->listing($module, $village, name: 'Chosen listing');
        }
        for ($index = 0; $index < 21; $index++) {
            $this->listing($expectedModules[0], $village, name: 'Chosen listing');
        }
        $this->listing($expectedModules[0], $village, 'pending', 'Chosen listing');
        $this->listing($expectedModules[0], $this->village('Other village'), name: 'Chosen listing');
        $path = '/api/v1/tourist/listings?village_id='.$village->id.'&q=Chosen&sort=name';
        $total = 21 + count($expectedModules);
        $first = $this->getJson($path.'&explore_tab='.$tab)->assertOk()->assertJsonCount(10, 'data')
            ->assertJsonPath('meta.total', $total)->assertJsonPath('meta.last_page', 3);
        $second = $this->getJson($path.'&explore_tab='.$tab.'&page=2')->assertOk()
            ->assertJsonCount(10, 'data')->assertJsonPath('meta.total', $total);
        $third = $this->getJson($path.'&explore_tab='.$tab.'&page=3')->assertOk()
            ->assertJsonCount($total - 20, 'data')->assertJsonPath('meta.total', $total);
        $actual = collect([...$first->json('data'), ...$second->json('data'), ...$third->json('data')])->pluck('module')->unique()->sort()->values()->all();
        sort($expectedModules);
        $this->assertSame($expectedModules, $actual);
        $this->getJson($path)->assertOk()->assertJsonPath('meta.total', 27);
        $this->getJson($path.'&explore_tab='.$tab.'&module=attractions')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson($path.'&explore_tab='.$tab.'&module=offerings')->assertOk()
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.module', 'offerings');
    }

    /** @return array<string, array{string, string}> */
    public static function experienceStateAndSort(): array
    {
        return [
            'Odisha newest' => ['Odisha', 'newest'],
            'Jharkhand newest' => ['Jharkhand', 'newest'],
            'Odisha name' => ['Odisha', 'name'],
            'Jharkhand name' => ['Jharkhand', 'name'],
        ];
    }

    #[DataProvider('modules')]
    public function test_village_listing_availability_matches_public_content_and_updates_after_deactivation(string $module): void
    {
        $available = $this->village('With public listing');
        $empty = $this->village('No listings');
        $pending = $this->village('Pending listing');
        $inactive = $this->village('Deactivated listing');
        $deleted = $this->village('Deleted listing');
        $published = $this->listing($module, $available);
        $this->listing($module, $pending, 'pending');
        $this->listing($module, $inactive, 'deactivated');
        $this->listing($module, $deleted)->delete();

        DB::enableQueryLog();
        try {
            $response = $this->getJson('/api/v1/registration-locations?state=Odisha')->assertOk()
                ->assertJsonCount(5, 'data.villages');
            $queries = DB::getQueryLog();
        } finally {
            DB::disableQueryLog();
            DB::flushQueryLog();
        }
        $villages = collect($response->json('data.villages'))->keyBy('id');
        $this->assertTrue($villages[$available->id]['has_listings'] ?? null);
        foreach ([$empty, $pending, $inactive, $deleted] as $village) {
            $this->assertFalse($villages[$village->id]['has_listings'] ?? null);
        }
        $this->assertCount(6, $queries);

        $published->forceFill(['status' => 'deactivated'])->save();
        $refreshed = $this->getJson('/api/v1/registration-locations?state=Odisha')->assertOk();
        $this->assertFalse(collect($refreshed->json('data.villages'))->keyBy('id')[$available->id]['has_listings']);
    }

    /** @return array<string, array{string, int}> */
    public static function experienceCountSorts(): array
    {
        return ['newest' => ['newest', 3], 'name' => ['name', 3], 'nearest' => ['nearest', 2]];
    }

    #[DataProvider('experienceCountSorts')]
    public function test_experience_totals_count_filtered_records_without_ranking(string $sort, int $total): void
    {
        $village = $this->village();
        $tour = $this->listing('tours', $village);
        $tour->forceFill(['latitude' => 19, 'longitude' => 82])->save();
        $tour->villages()->attach($this->village('Second location'));
        $this->listing('local-businesses', $village)->forceFill(['latitude' => 19.01, 'longitude' => 82])->save();
        $this->listing('tours', $village)->forceFill(['latitude' => 25, 'longitude' => 85])->save();
        $this->listing('tours', $village, 'pending')->forceFill(['latitude' => 19, 'longitude' => 82])->save();
        $filters = ['explore_tab' => 'experience', 'state_id' => $village->state_id, 'sort' => $sort];
        if ($sort === 'nearest') {
            $filters += ['latitude' => 19, 'longitude' => 82, 'radius_km' => 50];
        }

        DB::enableQueryLog();
        try {
            $this->getJson('/api/v1/tourist/listings?'.http_build_query($filters))->assertOk()
                ->assertJsonPath('meta.total', $total)->assertJsonCount($total, 'data');
            $queries = collect(DB::getQueryLog())->pluck('query')->map(fn (string $query): string => strtolower($query));
        } finally {
            DB::disableQueryLog();
            DB::flushQueryLog();
        }
        $counts = $queries->filter(fn (string $query): bool => str_contains($query, 'count(*)'));
        $this->assertCount(1, $counts);
        $this->assertStringNotContainsString('row_number()', $counts->first());
        $this->assertCount(1, $queries->filter(fn (string $query): bool => str_contains($query, 'row_number()')));
    }

    #[DataProvider('experienceStateAndSort')]
    public function test_experiences_alternate_modules_across_pages_in_each_state(string $stateName, string $sort): void
    {
        $this->freezeTime();
        $state = State::query()->where('name', $stateName)->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Chosen district']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => $state->name, 'district' => $district->name]);
        $expected = [];
        for ($index = 1; $index <= 12; $index++) {
            $suffix = str_pad((string) $index, 2, '0', STR_PAD_LEFT);
            $tour = $this->listing('tours', $village, name: 'Z Tour '.$suffix);
            $tour->forceFill(['updated_at' => now()->subMinutes($index)])->save();
            $business = $this->listing('local-businesses', $village, name: 'A Business '.$suffix);
            $business->forceFill(['updated_at' => now()->subDay()->subMinutes($index)])->save();
            $expected[] = ['module' => 'tours', 'id' => $tour->id];
            $expected[] = ['module' => 'local-businesses', 'id' => $business->id];
        }
        $otherState = State::query()->where('name', '!=', $stateName)->firstOrFail();
        $otherDistrict = District::query()->firstOrCreate(['state_id' => $otherState->id, 'name' => 'Other district']);
        $otherVillage = Village::factory()->create(['state_id' => $otherState->id, 'district_id' => $otherDistrict->id, 'state' => $otherState->name, 'district' => $otherDistrict->name]);
        $this->listing('tours', $otherVillage, name: 'A hidden state tour');
        $this->listing('local-businesses', $village, 'pending', 'A hidden pending business');
        $this->listing('offerings', $village, name: 'A separate offering');

        $path = '/api/v1/tourist/listings?explore_tab=experience&state_id='.$state->id.'&sort='.$sort;
        $actual = [];
        foreach ([10, 10, 4] as $page => $count) {
            $response = $this->getJson($path)->assertOk()->assertJsonCount($count, 'data')
                ->assertJsonPath('meta.total', 24)->assertJsonPath('meta.per_page', 10)
                ->assertJsonPath('meta.current_page', $page + 1)->assertJsonPath('meta.last_page', 3);
            $items = collect($response->json('data'))->map(fn (array $row): array => ['module' => $row['module'], 'id' => $row['id']])->all();
            $this->assertSame(array_slice($expected, $page * 10, 10), $items);
            $actual = [...$actual, ...$items];
            $path = $response->json('links.next');
        }
        $this->assertSame($expected, $actual);
        $this->assertNull($path);
    }

    /** @return array<string, array{int, int, list<string>}> */
    public static function unevenExperiences(): array
    {
        return [
            'businesses fill after tours run out' => [2, 14, ['tours', 'local-businesses', 'tours', 'local-businesses', ...array_fill(0, 12, 'local-businesses')]],
            'tours fill after businesses run out' => [14, 2, ['tours', 'local-businesses', 'tours', 'local-businesses', ...array_fill(0, 12, 'tours')]],
            'only tours' => [12, 0, array_fill(0, 12, 'tours')],
            'only businesses' => [0, 12, array_fill(0, 12, 'local-businesses')],
            'empty' => [0, 0, []],
        ];
    }

    /** @param list<string> $expectedModules */
    #[DataProvider('unevenExperiences')]
    public function test_experiences_fill_pages_when_either_module_runs_out(int $tourCount, int $businessCount, array $expectedModules): void
    {
        $this->freezeTime();
        $village = $this->village();
        $expectedIds = ['tours' => [], 'local-businesses' => []];
        foreach (['tours' => $tourCount, 'local-businesses' => $businessCount] as $module => $count) {
            for ($index = 0; $index < $count; $index++) {
                $expectedIds[$module][] = $this->listing($module, $village)->id;
            }
        }
        $total = $tourCount + $businessCount;
        $actual = [];
        for ($page = 1; $page <= max(1, (int) ceil($total / 10)); $page++) {
            $response = $this->getJson('/api/v1/tourist/listings?explore_tab=experience&page='.$page)
                ->assertOk()->assertJsonPath('meta.total', $total)->assertJsonCount(min(10, max(0, $total - ($page - 1) * 10)), 'data');
            $actual = [...$actual, ...$response->json('data')];
        }
        $this->assertSame($expectedModules, array_column($actual, 'module'));
        foreach ($expectedIds as $module => $ids) {
            $this->assertSame($ids, collect($actual)->where('module', $module)->pluck('id')->values()->all());
        }
        $this->getJson('/api/v1/tourist/listings?explore_tab=experience&page=3')
            ->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.total', $total);
    }

    public function test_excluding_the_only_tab_module_returns_an_empty_page(): void
    {
        $this->listing('events', $this->village());
        $this->getJson('/api/v1/tourist/listings?explore_tab=events&exclude_module=events&page=2')
            ->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.total', 0)
            ->assertJsonPath('meta.current_page', 2)->assertJsonPath('meta.last_page', 1);
    }

    public function test_unknown_explore_tab_is_rejected(): void
    {
        $this->getJson('/api/v1/tourist/listings?explore_tab=unknown')->assertUnprocessable()->assertJsonValidationErrors('explore_tab');
    }

    #[DataProvider('modules')]
    public function test_details_include_only_active_travel_connections_for_each_assigned_village(string $module): void
    {
        $first = $this->village('Kotpad');
        $second = $this->village('Dasmantpur');
        $empty = $this->village('No connections');
        $inactive = $this->village('Hidden village');
        $inactive->forceFill(['status' => 'inactive'])->save();
        $record = $this->listing($module, $first);
        $record->villages()->attach([$second->id, $empty->id, $inactive->id]);
        $airport = Airport::query()->create(['name' => 'Jeypore Airport']);
        $otherAirport = Airport::query()->create(['name' => 'Bhubaneswar Airport']);
        $station = RailStation::query()->create(['name' => 'Koraput Railway Station']);
        $otherStation = RailStation::query()->create(['name' => 'Jeypore Railway Station']);
        $hiddenAirport = Airport::query()->create(['name' => 'Inactive airport']);
        $hiddenAirport->forceFill(['status' => 'inactive'])->save();
        $hiddenStation = RailStation::query()->create(['name' => 'Inactive station']);
        $hiddenStation->forceFill(['status' => 'inactive'])->save();
        $first->airports()->attach([$airport->id, $otherAirport->id, $hiddenAirport->id]);
        $first->railStations()->attach([$station->id, $hiddenStation->id]);
        $second->airports()->attach($airport);
        $second->railStations()->attach($otherStation);
        $inactive->airports()->attach($airport);
        $unassigned = $this->village('Unassigned village');
        $unassigned->railStations()->attach($otherStation);

        $response = $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()
            ->assertJsonCount(3, 'data.villages');
        $villages = collect($response->json('data.villages'))->keyBy('name');
        $this->assertSame(['Bhubaneswar Airport', 'Jeypore Airport'], $villages['Kotpad']['airports']);
        $this->assertSame(['Koraput Railway Station'], $villages['Kotpad']['rail_stations']);
        $this->assertSame(['Jeypore Airport'], $villages['Dasmantpur']['airports']);
        $this->assertSame(['Jeypore Railway Station'], $villages['Dasmantpur']['rail_stations']);
        $this->assertSame([], $villages['No connections']['airports']);
        $this->assertSame([], $villages['No connections']['rail_stations']);
    }

    public function test_travel_connections_are_loaded_in_batches_for_multiple_villages(): void
    {
        $first = $this->village();
        $record = $this->listing('tours', $first);
        $airport = Airport::query()->create(['name' => 'Jeypore Airport']);
        $station = RailStation::query()->create(['name' => 'Koraput Railway Station']);
        foreach ([$first, $this->village('Dasmantpur'), $this->village('Jeypore')] as $village) {
            $record->villages()->syncWithoutDetaching($village);
            $village->airports()->attach($airport);
            $village->railStations()->attach($station);
        }

        DB::enableQueryLog();
        try {
            $this->getJson('/api/v1/tourist/listings/tours/'.$record->id)->assertOk()
                ->assertJsonCount(3, 'data.villages');
            $queries = collect(DB::getQueryLog())->pluck('query');
        } finally {
            DB::disableQueryLog();
            DB::flushQueryLog();
        }
        $this->assertSame(1, $queries->filter(fn (string $query): bool => str_contains($query, 'airport_village'))->count());
        $this->assertSame(1, $queries->filter(fn (string $query): bool => str_contains($query, 'rail_station_village'))->count());
    }

    #[DataProvider('modules')]
    public function test_public_support_contacts_are_the_last_fallback_for_every_listing_type(string $module): void
    {
        $village = $this->village();
        $record = $this->listing($module, $village);
        $record->forceFill(['created_by' => User::factory()->create(['role' => 'super_admin', 'email' => 'private-admin@example.test'])->id])->save();
        if (in_array($module, ['events', 'local-businesses'], true)) {
            $record->forceFill(['contact_number' => ''])->save();
        }
        if ($module === 'accommodations') {
            $record->contacts()->delete();
        }
        $support = AppContactSetting::factory()->create(['id' => 1]);
        $path = '/api/v1/tourist/listings/'.$module.'/'.$record->id;
        $this->getJson($path)->assertOk()->assertJsonPath('data.contact_numbers', [$support->phone])
            ->assertJsonPath('data.enquiry_handler', 'setu')->assertJsonMissing(['private-admin@example.test']);
        $host = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved', 'phone' => '9876543211']);
        $record->villagers()->attach($host);
        $this->getJson($path)->assertOk()->assertJsonPath('data.contact_numbers', [$host->phone])->assertJsonPath('data.enquiry_handler', 'host');
        $host->forceFill(['approval_status' => 'pending'])->save();
        $this->getJson($path)->assertOk()->assertJsonPath('data.contact_numbers', [$support->phone])->assertJsonPath('data.enquiry_handler', 'setu');
        $support->forceFill(['phone' => null, 'email' => null])->save();
        $this->getJson($path)->assertOk()->assertJsonPath('data.contact_numbers', [])->assertJsonPath('data.can_enquire', true);
    }
}
