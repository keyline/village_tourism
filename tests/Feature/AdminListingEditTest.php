<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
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
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class AdminListingEditTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        Storage::fake('local');
    }

    /** @return array<string, array{string, string}> */
    public static function listingStates(): array
    {
        $cases = [];
        foreach (array_keys(ContentModules::MODELS) as $module) {
            foreach (['pending', 'approved', 'deapproved', 'deactivated'] as $status) {
                $cases[$module.' '.$status] = [$module, $status];
            }
        }

        return $cases;
    }

    /** @return array<string, mixed> */
    private function details(string $module): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
        $categoryName = match ($module) {
            'events' => 'Event', 'accommodations' => 'Accommodation', 'local-businesses' => 'Product', default => 'Service',
        };
        Category::query()->where('name', $categoryName)->first() ?? Category::factory()->create(['name' => $categoryName]);
        $data = ['latitude' => 19.1234567, 'longitude' => 82.7654321, 'name' => 'Community listing', 'state_id' => $state->id, 'district_id' => $district->id, 'village_ids' => [$village->id]];
        if ($module !== 'accommodations') {
            $data['description'] = 'Meet the community and explore local heritage.';
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $data['short_description'] = 'Discover community heritage';
            $data['types'] = [$module === 'tours' ? 'Cultural' : 'Natural Heritage'];
        }
        if ($module === 'tours') {
            $data['community_ids'] = [Community::factory()->create()->id];
        }
        if ($module === 'events') {
            $data += ['types' => ['Festival'], 'time_mode' => 'months', 'from_month' => 1, 'to_month' => 2];
        }
        if ($module === 'accommodations') {
            $data += ['taluka_id' => Taluka::query()->create(['state_id' => $state->id, 'district_id' => $district->id, 'name' => 'Jeypore'])->id,
                'accommodation_type_id' => AccommodationType::query()->firstOrCreate(['name' => 'Homestay'])->id];
        }
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $data['offering_type_ids'] = [OfferingType::query()->firstOrFail()->id];
        }
        if ($module === 'offerings') {
            $data['location_text'] = 'Community centre';
        }
        if ($module === 'local-businesses') {
            $data += ['contact_person' => 'Artisan', 'contact_number' => '9876543210', 'product_category_ids' => [ProductCategory::query()->firstOrFail()->id]];
        }

        return $data;
    }

    #[DataProvider('listingStates')]
    public function test_admin_batch_photo_edit_keeps_status_approval_metadata_visibility_and_review_history(string $module, string $status): void
    {
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $data = $this->details($module);
        $this->post(route('admin.'.$module.'.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $record = ContentModules::MODELS[$module]::query()->firstOrFail();
        if ($status === 'approved') {
            $owner = VillagerProfile::factory()->create(['village_id' => $data['village_ids'][0], 'approval_status' => 'approved']);
            $record->forceFill(['created_by' => $owner->user_id])->save();
        }
        if ($status === 'pending') {
            $record->forceFill(['status' => 'pending', 'reviewed_by' => null, 'reviewed_at' => null])->save();
        }
        if (in_array($status, ['deapproved', 'deactivated'], true)) {
            $action = $status === 'deapproved' ? 'deapprove' : 'deactivate';
            $this->post(route('admin.'.$module.'.'.$action, $record), ['version' => $record->version])->assertRedirect();
            $record->refresh();
        }
        $this->get(route('admin.'.$module.'.edit', $record))->assertOk()
            ->assertSee('data-photo-picker multiple', false)->assertSee('Add photos')->assertSee('Admin edits keep the current approval status.');
        $before = $record->getAttributes();
        $reviewsTable = match ($module) {
            'tours' => 'tour_reviews', 'attractions' => 'attraction_reviews', 'events' => 'event_reviews',
            'accommodations' => 'accommodation_reviews', 'offerings' => 'offering_reviews', 'local-businesses' => 'local_business_reviews',
        };
        $reviews = DB::table($reviewsTable)->count();
        $notifications = DB::table('notifications')->count();
        $this->travel(1)->minutes();
        $path = route('admin.'.$module.'.update', $record);
        $this->put($path, [...$data, 'name' => 'Updated community listing', 'version' => $before['version'], 'photos' => [
            ['file' => UploadedFile::fake()->image('first.jpg'), 'description' => 'Village trail'],
            ['file' => UploadedFile::fake()->image('second.png')],
        ]])->assertRedirect(route('admin.'.$module.'.show', $record))->assertSessionHasNoErrors()->assertSessionHas('status', fn (string $message): bool => ! str_contains($message, 'sent for review'));
        $record->refresh();
        $this->assertSame($status, $record->status);
        $this->assertSame($before['reviewed_by'], $record->reviewed_by);
        $this->assertSame($before['reviewed_at'], $record->getRawOriginal('reviewed_at'));
        $this->assertSame($before['created_by'], $record->created_by);
        $this->assertSame($before['version'] + 1, $record->version);
        $this->assertSame($reviews, DB::table($reviewsTable)->count());
        $this->assertDatabaseCount('notifications', $notifications);
        $this->assertSame(2, $record->photos()->count());
        $this->assertSame('Village trail', $record->photos()->firstOrFail()->description);
        $response = $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id);
        if ($status === 'approved') {
            $response->assertOk()->assertJsonPath('data.name', 'Updated community listing')->assertJsonCount(2, 'data.photos');
        } else {
            $response->assertNotFound();
        }
        $this->put($path, [...$data, 'version' => $before['version']])->assertConflict();
        $this->put($path, [...$data, 'version' => $record->version, 'status' => 'approved'])->assertStatus(422);
        $this->assertSame($status, $record->fresh()->status);
        $this->assertSame($before['version'] + 1, $record->fresh()->version);
    }

    /** @return array<string, array{string}> */
    public static function listingModules(): array
    {
        return array_combine(array_keys(ContentModules::MODELS), array_map(fn (string $module): array => [$module], array_keys(ContentModules::MODELS)));
    }

    #[DataProvider('listingModules')]
    public function test_listing_conflicts_explain_the_reason_without_changing_state_and_keep_json_responses(string $module): void
    {
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->post(route('admin.'.$module.'.store'), $this->details($module))->assertRedirect()->assertSessionHasNoErrors();
        $record = ContentModules::MODELS[$module]::query()->firstOrFail();
        $before = $record->getAttributes();
        $path = route('admin.'.$module.'.approve', $record);
        $this->post($path, ['version' => $record->version + 1])->assertConflict()->assertViewIs('admin.action-conflict')
            ->assertSee('Action could not be completed')->assertSee('changed')
            ->assertSee(route('admin.'.$module.'.show', $record), false)->assertSee(route('admin.'.$module.'.edit', $record), false);
        $this->withCredentials()->postJson($path, ['version' => $record->version + 1])->assertConflict()
            ->assertJsonStructure(['message'])->assertDontSee('<html', false);
        $this->assertSame($before, $record->fresh()->getAttributes());
    }
}
