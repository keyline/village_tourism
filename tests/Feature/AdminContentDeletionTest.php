<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Announcement;
use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\Enquiry;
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
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Mockery;
use Mockery\MockInterface;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class AdminContentDeletionTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): User
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    private function listing(string $module, string $status = 'approved'): Model
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
        $owner = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $data = ['name' => $module.' experience', 'youtube_video_urls' => []];
        if ($module !== 'attractions') {
            $data['category_id'] = Category::factory()->create()->id;
        }
        if ($module !== 'accommodations') {
            $data['description'] = 'Discover local crafts and heritage.';
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $data['short_description'] = 'Village experience';
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $data['types'] = ['Cultural'];
        }
        if ($module === 'events') {
            $data += ['time_mode' => 'dates', 'from_date' => '2027-01-01', 'to_date' => '2027-01-02'];
        }
        if ($module === 'accommodations') {
            $data += ['accommodation_type_id' => AccommodationType::query()->firstOrCreate(['name' => 'Homestay'])->id,
                'taluka_id' => Taluka::query()->firstOrCreate(['name' => 'Jeypore', 'state_id' => $state->id, 'district_id' => $district->id])->id];
        }
        if ($module === 'offerings') {
            $data['location_text'] = 'Village community centre';
        }
        if ($module === 'local-businesses') {
            $data += ['contact_person' => 'Host', 'contact_number' => '9876543210'];
        }
        $record = new (ContentModules::MODELS[$module]);
        $record->fill($data);
        $record->forceFill(['status' => $status, 'version' => 3, 'created_by' => $owner->user_id])->save();
        $record->villages()->attach($village);
        $record->villagers()->attach($owner);
        if ($module === 'tours') {
            $record->communities()->attach(Community::factory()->create());
        }
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $record->offeringTypes()->attach(OfferingType::query()->firstOrCreate(['name' => 'Handloom']));
        }
        if ($module === 'local-businesses') {
            $record->productCategories()->attach(ProductCategory::query()->firstOrCreate(['name' => 'Baskets']));
        }
        if ($module === 'accommodations') {
            $record->contacts()->create(['number' => '9876543210']);
        }

        return $record->refresh();
    }

    private function photo(Model $record): Model
    {
        $path = 'private/deletion-tests/'.$record->getTable().'/'.$record->id;
        Storage::disk('local')->put($path.'.jpg', 'full image');
        Storage::disk('local')->put($path.'-thumb.jpg', 'thumbnail');

        return $record->photos()->create(['path' => $path.'.jpg', 'thumbnail_path' => $path.'-thumb.jpg', 'mime_type' => 'image/jpeg']);
    }

    /** @return array<string, array{string}> */
    public static function modules(): array
    {
        return array_combine(array_keys(ContentModules::MODELS), array_map(fn (string $module): array => [$module], array_keys(ContentModules::MODELS)));
    }

    #[DataProvider('modules')]
    public function test_admin_soft_deletes_each_type_preserving_its_data_photos_and_enquiries(string $module): void
    {
        Storage::fake('local');
        Log::spy();
        $admin = $this->signIn();
        $record = $this->listing($module);
        $other = $this->listing($module);
        $photo = $this->photo($record);
        $otherPhoto = $this->photo($other);
        $owner = $record->villagers()->firstOrFail();
        $villageId = $record->villages()->firstOrFail()->id;
        $enquiry = Enquiry::factory()->create(['module' => $module, 'content_id' => $record->id, 'listing_name' => $record->name]);
        $enquiry->recipients()->attach($owner);
        $name = Str::snake(class_basename($record));
        DB::table($name.'_reviews')->insert([$name.'_id' => $record->id, 'version' => 1, 'decision' => 'approved', 'reviewed_by' => $admin->id, 'created_at' => now()]);
        $url = route('admin.content.destroy', ['module' => $module, 'content' => $record->id]);
        $this->get(route('admin.'.$module.'.index'))->assertOk()
            ->assertSee(route('admin.'.$module.'.show', $record), false)
            ->assertDontSee('aria-label="Delete ', false)
            ->assertDontSee('action="'.$url.'"', false);
        $this->get(route('admin.'.$module.'.show', $record))->assertOk()
            ->assertSee('action="'.$url.'"', false)->assertSee('name="_method" value="DELETE"', false)
            ->assertSee('Its data, photos and existing enquiries will be kept.');
        $this->assertDatabaseHas($record->getTable(), ['id' => $record->id]);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk();
        $this->delete($url, ['version' => $record->version])->assertRedirect(route('admin.'.$module.'.index'))->assertSessionHas('status', 'Listing deleted. Its data and photos have been kept.');
        $this->assertSoftDeleted($record);
        $this->assertDatabaseHas($record->getTable(), ['id' => $record->id, 'name' => $record->name, 'status' => 'approved', 'version' => 3]);
        $trashed = $record::withTrashed()->findOrFail($record->id);
        $this->assertSame([$villageId], $trashed->villages->modelKeys());
        $this->assertSame([$owner->id], $trashed->villagers->modelKeys());
        foreach (match ($module) {
            'tours' => ['communities'],
            'offerings' => ['offeringTypes'],
            'local-businesses' => ['offeringTypes', 'productCategories'],
            'accommodations' => ['contacts'],
            default => [],
        } as $relation) {
            $this->assertCount(1, $trashed->{$relation});
        }
        $this->assertDatabaseHas($other->getTable(), ['id' => $other->id]);
        $this->assertModelExists($photo);
        Storage::disk('local')->assertExists([$photo->path, $photo->thumbnail_path]);
        Storage::disk('local')->assertExists([$otherPhoto->path, $otherPhoto->thumbnail_path]);
        $this->assertDatabaseHas($name.'_reviews', [$name.'_id' => $record->id, 'decision' => 'approved']);
        $this->assertDatabaseHas('villager_profiles', ['id' => $owner->id]);
        $this->assertDatabaseHas('villages', ['id' => $villageId]);
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'listing_name' => $record->name]);
        $this->assertSame([$owner->id], $enquiry->recipients()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.enquiries.show', $enquiry))->assertOk()->assertSee($record->name);
        $this->post(route('admin.enquiries.reply', $enquiry), ['message' => 'This listing is no longer available.'])->assertRedirect();
        $this->assertSame('replied', $enquiry->fresh()->status);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertNotFound();
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id.'/photos/'.$photo->id)->assertNotFound();
        $this->getJson('/api/v1/tourist/listings?module='.$module)->assertOk()->assertJsonPath('meta.total', 1);
        $this->get(route('admin.'.$module.'.index'))->assertOk()->assertDontSee($url, false);
        foreach (['show', 'edit'] as $page) {
            $this->get(route('admin.'.$module.'.'.$page, $record))->assertNotFound();
        }
        $this->get(route('admin.'.$module.'.photos.show', [$record, $photo, 'thumbnail']))->assertNotFound();
        $token = app(VillagerSession::class)->issue($owner->phone);
        $this->withHeader('Authorization', 'Bearer '.$token);
        $this->getJson('/api/v1/villager/content/'.$module)->assertOk()->assertJsonPath('meta.total', 0);
        $this->getJson('/api/v1/villager/content/'.$module.'/'.$record->id)->assertNotFound();
        $this->getJson('/api/v1/villager/content/'.$module.'/'.$record->id.'/photos/'.$photo->id)->assertNotFound();
        $this->postJson('/api/v1/villager/content/'.$module.'/'.$record->id.'/reactivate', ['version' => 3])->assertNotFound();
        $this->post(route('admin.'.$module.'.reactivate', $record), ['version' => 3])->assertNotFound();
        $this->delete($url, ['version' => $record->version])->assertNotFound();
        Log::shouldHaveReceived('info')->with('Listing soft deleted by admin.', Mockery::on(fn (array $context): bool => $context['module'] === $module && $context['content_id'] === $record->id && $context['admin_id'] === $admin->id))->once();
        $trashed->restore();
        $this->assertNotSoftDeleted($record);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk();
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id.'/photos/'.$photo->id)->assertOk();
    }

    public function test_delete_requires_an_active_super_admin(): void
    {
        $record = $this->listing('tours');
        $url = route('admin.content.destroy', ['module' => 'tours', 'content' => $record->id]);
        $this->delete($url, ['version' => 3])->assertRedirect(route('admin.login'));
        foreach (['villager', 'tourist', 'super_admin'] as $role) {
            $user = User::factory()->create(['role' => $role, 'is_active' => $role !== 'super_admin']);
            $this->withCookie('admin_token', app(AdminToken::class)->issue($user));
            $this->delete($url, ['version' => 3])->assertRedirect(route('admin.login'));
            $this->assertNotSoftDeleted($record);
        }
    }

    public function test_stale_and_invalid_deletions_keep_the_listing_and_photos(): void
    {
        Storage::fake('local');
        $this->signIn();
        $this->withCredentials();
        $record = $this->listing('tours');
        $photo = $this->photo($record);
        $url = route('admin.content.destroy', ['module' => 'tours', 'content' => $record->id]);
        $this->deleteJson($url, ['version' => 2])->assertConflict()->assertJsonPath('message', 'This listing has changed. Reload it before deleting.');
        foreach ([[], ['version' => 0], ['version' => ['3']], ['version' => 'invalid']] as $payload) {
            $this->deleteJson($url, $payload)->assertUnprocessable()->assertJsonValidationErrors('version');
        }
        $this->deleteJson($url, ['version' => 3, 'status' => 'approved'])->assertUnprocessable();
        $this->delete('/admin/users/'.$record->created_by, ['version' => 3])->assertNotFound();
        $this->delete('/admin/tours/not-an-id', ['version' => 3])->assertStatus(405);
        $this->assertDatabaseHas('tours', ['id' => $record->id, 'version' => 3, 'deleted_at' => null]);
        Storage::disk('local')->assertExists([$photo->path, $photo->thumbnail_path]);
    }

    /** @return array<string, array{string}> */
    public static function nonPublicStatuses(): array
    {
        return ['pending' => ['pending'], 'deapproved' => ['deapproved'], 'deactivated' => ['deactivated']];
    }

    #[DataProvider('nonPublicStatuses')]
    public function test_non_public_listings_can_be_deleted_without_photos(string $status): void
    {
        $this->signIn();
        $record = $this->listing('tours', $status);
        $this->delete(route('admin.content.destroy', ['module' => 'tours', 'content' => $record->id]), ['version' => 3])->assertRedirect();
        $this->assertSoftDeleted($record);
    }

    public function test_soft_deleting_does_not_access_file_storage(): void
    {
        $this->signIn();
        $record = $this->listing('tours');
        $photo = $record->photos()->create(['path' => 'private/photo.jpg', 'thumbnail_path' => 'private/thumb.jpg', 'mime_type' => 'image/jpeg']);
        Storage::shouldReceive('disk')->never();

        $this->delete(route('admin.content.destroy', ['module' => 'tours', 'content' => $record->id]), ['version' => 3])
            ->assertRedirect()->assertSessionHas('status', 'Listing deleted. Its data and photos have been kept.')
            ->assertSessionMissing('error');

        $this->assertSoftDeleted($record);
        $this->assertModelExists($photo);
    }

    public function test_soft_deleting_an_event_preserves_its_announcement_and_event_reference(): void
    {
        $this->signIn();
        $record = $this->listing('events');
        $announcement = Announcement::factory()->create(['event_id' => $record->id]);
        $this->delete(route('admin.content.destroy', ['module' => 'events', 'content' => $record->id]), ['version' => 3])->assertRedirect();
        $this->assertDatabaseHas('announcements', ['id' => $announcement->id, 'event_id' => $record->id]);
    }

    public function test_session_revocation_before_deletion_preserves_the_listing_and_photos(): void
    {
        Storage::fake('local');
        $admin = $this->signIn();
        $record = $this->listing('tours');
        $photo = $this->photo($record);
        $tokens = app(AdminToken::class);
        $token = $tokens->issue($admin);
        $identity = $tokens->verify($token);
        $this->withCookie('admin_token', $token);
        $this->mock(AdminToken::class, function (MockInterface $mock) use ($identity): void {
            $mock->shouldReceive('verify')->twice()->andReturn($identity, null);
        });
        $this->delete(route('admin.content.destroy', ['module' => 'tours', 'content' => $record->id]), ['version' => 3])->assertForbidden();
        $this->assertNotSoftDeleted($record);
        Storage::disk('local')->assertExists([$photo->path, $photo->thumbnail_path]);
    }
}
