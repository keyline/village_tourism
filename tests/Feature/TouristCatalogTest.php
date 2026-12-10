<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Services\ContentModules;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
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
        $first = $this->getJson('/api/v1/tourist/listings?sort=name')->assertOk()->assertJsonCount(20, 'data')->assertJsonPath('meta.total', 23);
        $second = $this->getJson('/api/v1/tourist/listings?sort=name&page=2')->assertOk()->assertJsonCount(3, 'data');
        $keys = array_map(fn ($row) => $row['module'].':'.$row['id'], [...$first->json('data'), ...$second->json('data')]);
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
}
