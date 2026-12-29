<?php

namespace Tests\Feature;

use App\Models\Accommodation;
use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminAccommodationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    /** @return array{Category, AccommodationType, Taluka} */
    private function masters(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $taluka = Taluka::query()->create(['state_id' => $state->id, 'district_id' => $district->id, 'name' => 'Jeypore']);

        return [Category::factory()->create(['name' => 'Accommodation']), AccommodationType::query()->create(['name' => 'Hotel']), $taluka];
    }

    /** @return array<string, mixed> */
    private function details(Category $category, AccommodationType $type, Taluka $taluka): array
    {
        $village = Village::factory()->create(['state_id' => $taluka->state_id, 'district_id' => $taluka->district_id]);

        return [
            'name' => 'Hotel Hello Jeypore',
            'category_id' => $category->id,
            'accommodation_type_id' => $type->id,
            'state_id' => $taluka->state_id,
            'district_id' => $taluka->district_id,
            'taluka_id' => $taluka->id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
            'contact_numbers' => ['9123456789', '9876543210'],
        ];
    }

    public function test_only_name_state_district_village_and_type_are_required_on_create_and_edit(): void
    {
        $this->signIn();
        [, $type, $taluka] = $this->masters();
        $village = Village::factory()->create(['state_id' => $taluka->state_id, 'district_id' => $taluka->district_id]);
        $requiredFields = [
            'name' => 'Village guest house',
            'accommodation_type_id' => $type->id,
            'state_id' => $taluka->state_id,
            'district_id' => $taluka->district_id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
        ];

        $this->get(route('admin.accommodations.create'))->assertOk()->assertDontSee('(optional)');
        $this->post(route('admin.accommodations.store'), [])
            ->assertSessionHasErrors(['name', 'accommodation_type_id', 'state_id', 'district_id', 'village_ids']);
        $this->post(route('admin.accommodations.store'), $requiredFields)
            ->assertRedirect()->assertSessionHasNoErrors();

        $accommodation = Accommodation::query()->firstOrFail();
        $this->assertNull($accommodation->taluka_id);
        $this->assertNull($accommodation->short_description);
        $this->assertNull($accommodation->description);
        $this->assertSame(0, $accommodation->contacts()->count());
        $this->get(route('admin.accommodations.index'))->assertOk()->assertSee('Village guest house');
        $this->get(route('admin.accommodations.show', $accommodation))->assertOk()->assertSee('Village guest house');
        $this->get(route('admin.accommodations.edit', $accommodation))->assertOk()->assertDontSee('(optional)');

        $this->put(route('admin.accommodations.update', $accommodation), [...$requiredFields, 'name' => 'Updated guest house', 'version' => 2])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('Updated guest house', $accommodation->fresh()->name);
    }

    public function test_accommodation_villagers_follow_selected_villages(): void
    {
        $this->signIn();
        [$category, $type, $taluka] = $this->masters();
        $village = Village::factory()->create(['state_id' => $taluka->state_id, 'district_id' => $taluka->district_id]);
        $otherVillage = Village::factory()->create(['state_id' => $taluka->state_id, 'district_id' => $taluka->district_id]);
        $villager = VillagerProfile::factory()->create(['village_id' => $village->id]);
        $data = $this->details($category, $type, $taluka);

        $this->get(route('admin.accommodations.create'))->assertOk()->assertSee('Enterprises');
        $this->post(route('admin.accommodations.store'), [...$data, 'villager_ids' => [$villager->id]])->assertSessionHasErrors('villager_ids');
        $this->post(route('admin.accommodations.store'), [...$data, 'village_ids' => [$otherVillage->id], 'villager_ids' => [$villager->id]])->assertSessionHasErrors('villager_ids');
        $this->post(route('admin.accommodations.store'), [...$data, 'village_ids' => [$village->id], 'villager_ids' => [$villager->id]])->assertRedirect();
        $accommodation = Accommodation::query()->firstOrFail();
        $this->assertSame([$village->id], $accommodation->villages()->pluck('villages.id')->all());
        $this->assertSame([$villager->id], $accommodation->villagers()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.accommodations.show', $accommodation))->assertOk()->assertSee($villager->user->name);

        $this->put(route('admin.accommodations.update', $accommodation), [...$data, 'version' => 2])->assertRedirect();
        $this->assertCount(1, $accommodation->villages()->get());
        $this->assertCount(0, $accommodation->villagers()->get());
    }

    public function test_admin_can_create_edit_and_review_accommodation_with_multiple_contacts(): void
    {
        [$category, $type, $taluka] = $this->masters();
        $data = $this->details($category, $type, $taluka);
        $data['youtube_video_urls'] = ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'];
        $this->get(route('admin.accommodations.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.accommodations.store'), $data)->assertRedirect(route('admin.login'));
        $this->signIn();
        $this->get(route('admin.accommodations.create'))->assertOk()->assertDontSee('name="category_id"', false)
            ->assertSee('id="accommodation-state"', false)->assertSee('id="accommodation-district"', false)
            ->assertSee('data-district-id="'.$taluka->district_id.'"', false)->assertSee('Hotel')
            ->assertSeeInOrder(['Taluka/Block', 'Locations / villages *']);
        $this->post(route('admin.accommodations.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $accommodation = Accommodation::query()->firstOrFail();
        $this->assertSame('approved', $accommodation->status);
        $this->assertSame($data['youtube_video_urls'], $accommodation->youtube_video_urls);
        $this->assertSame($taluka->id, $accommodation->taluka_id);
        $this->assertSame(['9123456789', '9876543210'], $accommodation->contacts()->pluck('number')->all());
        $this->get(route('admin.accommodations.index'))->assertOk()->assertSee('Hotel Hello Jeypore')->assertSee('Jeypore');
        $this->get(route('admin.accommodations.show', $accommodation))->assertOk()->assertSee('9876543210')->assertSee('Disapprove')->assertDontSee('Deapprove')->assertDontSee('>Delete</button>', false);

        $this->post(route('admin.accommodations.approve', $accommodation), ['version' => 2])->assertConflict();
        $this->assertSame('approved', $accommodation->fresh()->status);
        $this->post(route('admin.accommodations.deapprove', $accommodation), ['version' => 1])->assertConflict();
        $this->post(route('admin.accommodations.deapprove', $accommodation), ['version' => 2])->assertRedirect();
        $this->put(route('admin.accommodations.update', $accommodation), [...$data, 'version' => 3, 'contact_numbers' => ['9123456789']])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('deapproved', $accommodation->fresh()->status);
        $this->assertSame(['9123456789'], $accommodation->contacts()->pluck('number')->all());
        $this->post(route('admin.accommodations.deactivate', $accommodation), ['version' => 4])->assertRedirect();
        $this->get(route('admin.accommodations.edit', $accommodation))->assertOk();
        $this->assertDatabaseCount('accommodation_reviews', 3);
    }

    public function test_accommodation_rejects_wrong_taluka_disabled_type_and_unexpected_input(): void
    {
        $this->signIn();
        [$category, $type, $taluka] = $this->masters();
        $data = $this->details($category, $type, $taluka);
        $otherDistrict = District::query()->create(['state_id' => $taluka->state_id, 'name' => 'Mayurbhanj']);
        $otherTaluka = Taluka::query()->create(['state_id' => $taluka->state_id, 'district_id' => $otherDistrict->id, 'name' => 'Baripada']);
        $this->post(route('admin.accommodations.store'), [...$data, 'taluka_id' => $otherTaluka->id])->assertSessionHasErrors('taluka_id');
        $this->post(route('admin.accommodations.store'), [...$data, 'contact_numbers' => ['not a phone']])->assertSessionHasErrors('contact_numbers.0');
        $type->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.accommodations.store'), $data)->assertSessionHasErrors('accommodation_type_id');
        $this->post(route('admin.accommodations.store'), $data + ['status' => 'approved'])->assertStatus(422);
        $this->assertDatabaseCount('accommodations', 0);
    }

    public function test_approval_rechecks_active_taluka_and_type(): void
    {
        $this->signIn();
        [$category, $type, $taluka] = $this->masters();
        $this->post(route('admin.accommodations.store'), $this->details($category, $type, $taluka))->assertRedirect();
        $accommodation = Accommodation::query()->firstOrFail();
        $this->post(route('admin.accommodations.deapprove', $accommodation), ['version' => 2])->assertRedirect();
        $taluka->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.accommodations.approve', $accommodation), ['version' => 3])->assertConflict();
        $this->assertSame('deapproved', $accommodation->fresh()->status);
        $this->assertDatabaseCount('accommodation_reviews', 2);
    }

    public function test_accommodation_photos_are_private_and_can_be_replaced(): void
    {
        Storage::fake('local');
        $this->signIn();
        [$category, $type, $taluka] = $this->masters();
        $data = $this->details($category, $type, $taluka);
        $this->post(route('admin.accommodations.store'), [...$data, 'photos' => [
            ['file' => UploadedFile::fake()->image('front.jpg'), 'description' => 'Front view'],
            ['file' => UploadedFile::fake()->image('room.png')],
        ]])->assertRedirect();
        $accommodation = Accommodation::query()->firstOrFail();
        [$photo, $otherPhoto] = $accommodation->photos()->get()->all();
        $this->get(route('admin.accommodations.edit', $accommodation))->assertOk()->assertSee('Remove photo');
        $this->get(route('admin.accommodations.index'))->assertOk()->assertSee('Show Photos (2)')->assertSee('Front view');
        $this->get(route('admin.accommodations.photos.show', [$accommodation, $photo, 'original']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->withCookie('admin_token', 'invalid')->get(route('admin.accommodations.photos.show', [$accommodation, $photo, 'original']))->assertRedirect(route('admin.login'));
        $this->signIn();

        $this->put(route('admin.accommodations.update', $accommodation), [...$data, 'version' => 2, 'remove_photo_ids' => [(string) $photo->id], 'existing_photo_descriptions' => [$otherPhoto->id => 'Updated room'], 'photos' => [
            ['file' => UploadedFile::fake()->image('new.jpg'), 'description' => 'New front'],
        ]])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseMissing('accommodation_photos', ['id' => $photo->id]);
        $this->assertSame('Updated room', $otherPhoto->fresh()->description);
        $this->assertSame(2, $accommodation->photos()->count());
        Storage::disk('local')->assertMissing([$photo->path, $photo->thumbnail_path]);
        $this->get(route('admin.accommodations.photos.show', [$accommodation, $photo, 'original']))->assertNotFound();
        $this->post(route('admin.accommodations.store'), [...$data, 'name' => 'Another hotel'])->assertRedirect();
        $otherAccommodation = Accommodation::query()->where('name', 'Another hotel')->firstOrFail();
        $this->get(route('admin.accommodations.photos.show', [$otherAccommodation, $otherPhoto, 'original']))->assertNotFound();
    }
}
