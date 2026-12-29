<?php

namespace Tests\Feature;

use App\Models\Attraction;
use App\Models\District;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminAttractionTest extends TestCase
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

    /** @return array{Village, Village} */
    private function villages(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $attributes = ['state_id' => $state->id, 'district_id' => $district->id, 'state' => $state->name, 'district' => $district->name];

        return [Village::factory()->create($attributes), Village::factory()->create($attributes)];
    }

    /** @return array<string, mixed> */
    private function details(Village $first, Village $second): array
    {
        return [
            'name' => 'Gupteswar Cave Temple',
            'short_description' => 'A sacred cave in a forest landscape.',
            'description' => 'The temple and surrounding forest draw visitors throughout the year.',
            'state_id' => $first->state_id,
            'district_id' => $first->district_id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$first->id, $second->id],
            'types' => ['Cultural Heritage', 'Natural Heritage'],
        ];
    }

    public function test_only_attraction_name_location_and_type_are_required_on_create_and_edit(): void
    {
        $this->signIn();
        [$village] = $this->villages();
        $requiredFields = [
            'name' => 'Village nature site',
            'state_id' => $village->state_id,
            'district_id' => $village->district_id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
            'types' => ['Natural Heritage'],
        ];

        $this->get(route('admin.attractions.create'))->assertOk()
            ->assertSee('class="admin-multi-select-label">Enterprises</span>', false)->assertDontSee('Enterprises (optional)');
        $this->post(route('admin.attractions.store'), [])
            ->assertSessionHasErrors(['name', 'state_id', 'district_id', 'village_ids', 'types']);
        $this->post(route('admin.attractions.store'), $requiredFields)
            ->assertRedirect()->assertSessionHasNoErrors();

        $attraction = Attraction::query()->firstOrFail();
        $this->assertNull($attraction->short_description);
        $this->assertNull($attraction->description);
        $this->assertSame(0, $attraction->villagers()->count());
        $this->assertSame(0, $attraction->photos()->count());

        $this->get(route('admin.attractions.edit', $attraction))->assertOk()
            ->assertSee('class="admin-multi-select-label">Enterprises</span>', false)->assertDontSee('Enterprises (optional)');
        $this->put(route('admin.attractions.update', $attraction), [...$requiredFields, 'name' => 'Updated nature site', 'version' => 2])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('Updated nature site', $attraction->fresh()->name);
    }

    public function test_attraction_photos_can_be_added_and_access_is_scoped_to_the_record(): void
    {
        Storage::fake('local');
        $this->signIn();
        [$first, $second] = $this->villages();
        $data = $this->details($first, $second);
        $this->post(route('admin.attractions.store'), [...$data, 'photos' => [
            ['file' => UploadedFile::fake()->image('cave.jpg'), 'description' => 'Cave entrance'],
        ]])->assertRedirect();
        $attraction = Attraction::query()->firstOrFail();
        $photo = $attraction->photos()->firstOrFail();
        $this->assertSame(1, $attraction->photo_collected_status);
        $this->get(route('admin.attractions.photos.show', [$attraction, $photo, 'thumbnail']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->get(route('admin.attractions.index'))->assertOk()->assertSee('Show Photos (1)')->assertSee('Cave entrance');
        $this->post(route('admin.attractions.store'), [...$data, 'name' => 'Other attraction'])->assertRedirect();
        $other = Attraction::query()->where('name', 'Other attraction')->firstOrFail();
        $this->get(route('admin.attractions.photos.show', [$other, $photo, 'original']))->assertNotFound();
        $this->put(route('admin.attractions.update', $attraction), [...$data, 'version' => 2, 'existing_photo_descriptions' => [$photo->id => 'Updated caption']])->assertRedirect();
        $this->assertSame('Updated caption', $photo->fresh()->description);
    }

    public function test_edit_can_remove_selected_attraction_photo_and_keep_other_photos(): void
    {
        Storage::fake('local');
        $this->signIn();
        [$first, $second] = $this->villages();
        $data = $this->details($first, $second);
        $this->post(route('admin.attractions.store'), [...$data, 'photos' => [
            ['file' => UploadedFile::fake()->image('first.jpg'), 'description' => 'First'],
            ['file' => UploadedFile::fake()->image('second.jpg'), 'description' => 'Second'],
        ]])->assertRedirect();
        $attraction = Attraction::query()->firstOrFail();
        [$firstPhoto, $secondPhoto] = $attraction->photos()->get()->all();
        $this->get(route('admin.attractions.edit', $attraction))->assertOk()->assertSee('Selected for removal. Save changes to delete this photo.');

        $this->put(route('admin.attractions.update', $attraction), [
            ...$data,
            'version' => $attraction->version,
            'existing_photo_descriptions' => [$firstPhoto->id => 'First', $secondPhoto->id => 'Second'],
            'remove_photo_ids' => [(string) $firstPhoto->id],
        ])->assertRedirect(route('admin.attractions.show', $attraction))->assertSessionHasNoErrors();

        $this->assertDatabaseMissing('attraction_photos', ['id' => $firstPhoto->id]);
        $this->assertDatabaseHas('attraction_photos', ['id' => $secondPhoto->id]);
        $this->assertSame(1, $attraction->fresh()->photo_collected_status);
        Storage::disk('local')->assertMissing([$firstPhoto->path, $firstPhoto->thumbnail_path]);
        Storage::disk('local')->assertExists([$secondPhoto->path, $secondPhoto->thumbnail_path]);
    }

    public function test_photo_status_changes_when_first_photo_is_added_and_last_is_removed(): void
    {
        Storage::fake('local');
        $this->signIn();
        [$first, $second] = $this->villages();
        $data = $this->details($first, $second);
        $this->post(route('admin.attractions.store'), $data)->assertRedirect();
        $attraction = Attraction::query()->firstOrFail();
        $this->assertSame(0, $attraction->photo_collected_status);

        $this->put(route('admin.attractions.update', $attraction), [...$data, 'version' => 2, 'photos' => [
            ['file' => UploadedFile::fake()->image('new.jpg')],
        ]])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame(1, $attraction->fresh()->photo_collected_status);
        $photo = $attraction->photos()->firstOrFail();

        $this->put(route('admin.attractions.update', $attraction), [...$data, 'version' => 3, 'remove_photo_ids' => [$photo->id]])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame(0, $attraction->fresh()->photo_collected_status);
        $this->assertDatabaseCount('attraction_photos', 0);
        Storage::disk('local')->assertMissing([$photo->path, $photo->thumbnail_path]);
    }

    public function test_only_super_admin_can_create_and_review_a_multi_location_attraction(): void
    {
        [$first, $second] = $this->villages();
        $data = $this->details($first, $second);
        $data['youtube_video_urls'] = ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'];
        $this->get(route('admin.attractions.index'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.attractions.store'), $data)->assertRedirect(route('admin.login'));
        $this->assertDatabaseCount('attractions', 0);

        $this->signIn();
        $villager = VillagerProfile::factory()->create(['village_id' => $first->id]);
        $data['villager_ids'] = [$villager->id];
        $this->get(route('admin.attractions.create'))->assertOk()->assertSee('Natural Heritage')->assertSee('Cultural Heritage')
            ->assertSee('id="attraction-state"', false)->assertSee('id="attraction-district"', false)
            ->assertSee('data-district-id="'.$first->district_id.'"', false);
        $this->post(route('admin.attractions.store'), $data)->assertRedirect();
        $attraction = Attraction::query()->firstOrFail();
        $this->assertSame('approved', $attraction->status);
        $this->assertSame($data['youtube_video_urls'], $attraction->youtube_video_urls);
        $this->assertSame(['Cultural Heritage', 'Natural Heritage'], $attraction->types);
        $this->assertSame([$first->id, $second->id], $attraction->villages()->orderBy('villages.id')->pluck('villages.id')->all());
        $this->assertSame([$villager->id], $attraction->villagers()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.attractions.edit', $attraction))->assertOk()->assertSee('value="'.$villager->id.'" checked', false);
        $this->get(route('admin.attractions.show', $attraction))->assertOk()->assertSee('Gupteswar Cave Temple')->assertSee('Koraput')->assertSee('Disapprove')->assertDontSee('Deapprove')->assertDontSee('>Delete</button>', false);

        $this->post(route('admin.attractions.approve', $attraction), ['version' => 2])->assertConflict();
        $this->assertSame('approved', $attraction->fresh()->status);
        $this->post(route('admin.attractions.deapprove', $attraction), ['version' => 1])->assertConflict();
        $this->post(route('admin.attractions.deapprove', $attraction), ['version' => 2])->assertRedirect();
        $this->assertSame('deapproved', $attraction->fresh()->status);
        $this->post(route('admin.attractions.approve', $attraction), ['version' => 3])->assertRedirect();
        $this->assertSame('approved', $attraction->fresh()->status);
        $this->assertDatabaseCount('attraction_reviews', 3);
    }

    public function test_admin_edit_keeps_approval_and_stale_versions_are_rejected(): void
    {
        $this->signIn();
        [$first, $second] = $this->villages();
        $data = $this->details($first, $second);
        $this->post(route('admin.attractions.store'), $data)->assertRedirect();
        $attraction = Attraction::query()->firstOrFail();
        $this->post(route('admin.attractions.approve', $attraction), ['version' => 2])->assertConflict();
        $this->get(route('admin.attractions.edit', $attraction))->assertOk()->assertSee('value="'.$first->id.'" checked', false);
        $this->put(route('admin.attractions.update', $attraction), [...$data, 'name' => 'Updated attraction', 'version' => 2])->assertRedirect();
        $attraction->refresh();
        $this->assertSame('approved', $attraction->status);
        $this->assertNotNull($attraction->reviewed_by);
        $this->assertSame('Updated attraction', $attraction->name);
        $this->put(route('admin.attractions.update', $attraction), [...$data, 'version' => 2])->assertConflict();
        $this->post(route('admin.attractions.deactivate', $attraction), ['version' => 3])->assertRedirect();
        $this->assertSame('deactivated', $attraction->fresh()->status);
        $this->get(route('admin.attractions.edit', $attraction))->assertOk();
        $this->post(route('admin.attractions.approve', $attraction), ['version' => 4])->assertConflict();
        $this->assertDatabaseCount('attraction_reviews', 2);
    }

    public function test_state_district_village_and_type_validation_rejects_tampering(): void
    {
        $this->signIn();
        [$first, $second] = $this->villages();
        $data = $this->details($first, $second);
        $otherDistrict = District::query()->create(['state_id' => $first->state_id, 'name' => 'Mayurbhanj']);
        $otherVillage = Village::factory()->create(['state_id' => $first->state_id, 'district_id' => $otherDistrict->id, 'state' => 'Odisha', 'district' => 'Mayurbhanj']);
        $this->post(route('admin.attractions.store'), [...$data, 'village_ids' => [$first->id, $otherVillage->id]])->assertSessionHasErrors('village_ids.1');
        $this->post(route('admin.attractions.store'), [...$data, 'district_id' => $otherDistrict->id])->assertSessionHasErrors('village_ids.0');
        $this->post(route('admin.attractions.store'), [...$data, 'state_id' => State::query()->where('name', 'Jharkhand')->value('id')])->assertSessionHasErrors('district_id');
        $this->post(route('admin.attractions.store'), [...$data, 'types' => ['Unknown']])->assertSessionHasErrors('types.0');
        $this->post(route('admin.attractions.store'), [...$data, 'types' => ['Museum', 'Museum']])->assertSessionHasErrors('types.0');
        $this->post(route('admin.attractions.store'), $data + ['status' => 'approved'])->assertStatus(422);
        $this->assertDatabaseCount('attractions', 0);
    }

    public function test_inactive_location_blocks_approval_and_text_is_escaped(): void
    {
        $this->signIn();
        [$first, $second] = $this->villages();
        $data = $this->details($first, $second);
        $data['name'] = '<script>alert(1)</script>';
        $this->post(route('admin.attractions.store'), $data)->assertRedirect();
        $attraction = Attraction::query()->firstOrFail();
        $this->post(route('admin.attractions.deapprove', $attraction), ['version' => 2])->assertRedirect();
        $this->get(route('admin.attractions.show', $attraction))->assertOk()->assertSee('&lt;script&gt;', false)->assertDontSee($data['name'], false);
        $second->forceFill(['status' => 'retired'])->save();
        $this->post(route('admin.attractions.approve', $attraction), ['version' => 3])->assertConflict();
        $this->assertDatabaseCount('attraction_reviews', 2);
        $this->getJson('/api/v1/attractions')->assertNotFound();

        $second->forceFill(['status' => 'active'])->save();
        $this->post(route('admin.attractions.approve', $attraction), ['version' => 3])->assertRedirect();
        $this->assertSame('approved', $attraction->fresh()->status);
    }
}
