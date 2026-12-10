<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\State;
use App\Models\Tour;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminTourTest extends TestCase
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

        return [
            Village::factory()->create([...$attributes, 'latitude' => '19.1612320', 'longitude' => '82.3438550']),
            Village::factory()->create([...$attributes, 'latitude' => '18.8234538', 'longitude' => '82.1666042']),
        ];
    }

    /** @return array<string, mixed> */
    private function details(Category $category, Village $first, Village $second, Community $community): array
    {
        return [
            'name' => 'Kotpad Textile & Craft Trail',
            'short_description' => 'Handloom and natural dyes',
            'description' => 'Explore the local weaving tradition and meet community artisans.',
            'category_id' => $category->id,
            'state_id' => $first->state_id,
            'district_id' => $first->district_id,
            'village_ids' => [$first->id, $second->id],
            'community_ids' => [$community->id],
            'types' => ['Cultural', 'Craft'],
        ];
    }

    public function test_tour_directory_shows_serial_numbers_and_pagination_on_one_or_more_pages(): void
    {
        $admin = $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        for ($number = 1; $number <= 16; $number++) {
            $tour = new Tour;
            $tour->fill([
                'category_id' => $category->id,
                'name' => sprintf('Tour %02d', $number),
                'short_description' => 'A village tour',
                'description' => 'A test tour description.',
                'types' => ['Cultural'],
            ]);
            $tour->forceFill(['created_by' => $admin->id])->save();

            if ($number === 1) {
                $this->get(route('admin.tours.index'))->assertOk()
                    ->assertSee('S. No.')
                    ->assertDontSee('Timeline (IST)')
                    ->assertSee('<tr><td>1</td><td>Tour 01</td>', false)
                    ->assertSee('Page 1 of 1');
            }
        }

        $this->get(route('admin.tours.index', ['search' => 'Tour', 'status' => 'pending']))->assertOk()
            ->assertSee('<tr><td>1</td><td>Tour 16</td>', false)
            ->assertSee('Page 1 of 2')
            ->assertSee('search=Tour', false)
            ->assertSee('status=pending', false);
        $this->get(route('admin.tours.index', ['search' => 'Tour', 'status' => 'pending', 'page' => 2]))->assertOk()
            ->assertSee('<tr><td>16</td><td>Tour 01</td>', false)
            ->assertSee('Page 2 of 2')
            ->assertDontSee('Tour 16');
    }

    public function test_youtube_link_can_be_changed_or_removed_without_uploading_photos(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second, Community::factory()->create());

        $this->post(route('admin.tours.store'), [...$data, 'youtube_video_urls' => ['https://youtube.com.evil.example/watch?v=dQw4w9WgXcQ']])
            ->assertSessionHasErrors('youtube_video_urls.0');
        $this->post(route('admin.tours.store'), [...$data, 'youtube_video_urls' => ['https://youtu.be/dQw4w9WgXcQ']])->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->assertSame(0, $tour->photos()->count());
        $this->get(route('admin.tours.edit', $tour))->assertOk()->assertSee('https://youtu.be/dQw4w9WgXcQ');

        $this->put(route('admin.tours.update', $tour), [...$data, 'youtube_video_urls' => ['https://www.youtube.com/shorts/dQw4w9WgXcQ'], 'version' => 1])->assertRedirect();
        $this->assertSame(['https://www.youtube.com/shorts/dQw4w9WgXcQ'], $tour->fresh()->youtube_video_urls);
        $this->put(route('admin.tours.update', $tour), [...$data, 'youtube_video_urls' => [], 'version' => 2])->assertRedirect();
        $this->assertSame([], $tour->fresh()->youtube_video_urls);
    }

    public function test_villagers_can_be_assigned_only_from_selected_tour_villages(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $other = Village::factory()->create(['state_id' => $first->state_id, 'district_id' => $first->district_id]);
        $matching = VillagerProfile::factory()->create(['village_id' => $first->id]);
        $alsoMatching = VillagerProfile::factory()->create(['village_id' => $other->id]);
        $alsoMatching->villages()->sync([$second->id]);
        $unrelated = VillagerProfile::factory()->create(['village_id' => $other->id]);
        $data = $this->details($category, $first, $second, Community::factory()->create());

        $this->get(route('admin.tours.create'))->assertOk()->assertSee('Villagers (optional)')
            ->assertSee('data-village-ids="'.$first->id.'"', false);
        $this->post(route('admin.tours.store'), [...$data, 'villager_ids' => [$unrelated->id]])->assertSessionHasErrors('villager_ids');
        $this->assertDatabaseCount('tours', 0);
        $this->post(route('admin.tours.store'), [...$data, 'villager_ids' => [$matching->id, $alsoMatching->id]])->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->assertEqualsCanonicalizing([$matching->id, $alsoMatching->id], $tour->villagers()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee($matching->user->name);

        $this->get(route('admin.tours.edit', $tour))->assertOk()->assertSee('value="'.$matching->id.'" checked', false);
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => 1])->assertRedirect();
        $this->assertCount(0, $tour->villagers()->get());
    }

    public function test_tour_photos_can_be_added_viewed_and_replaced_privately(): void
    {
        Storage::fake('local');
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second, Community::factory()->create());
        $this->post(route('admin.tours.store'), [...$data, 'photos' => [
            ['file' => UploadedFile::fake()->image('first.jpg', 1600, 1200), 'description' => 'Waterfall'],
            ['file' => UploadedFile::fake()->image('second.png', 800, 600)],
        ]])->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->assertSame(2, $tour->photos()->count());
        $photo = $tour->photos()->firstOrFail();
        Storage::disk('local')->assertExists([$photo->path, $photo->thumbnail_path]);
        $this->get(route('admin.tours.photos.show', [$tour, $photo, 'original']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->withCookie('admin_token', 'invalid')->get(route('admin.tours.photos.show', [$tour, $photo, 'original']))->assertRedirect(route('admin.login'));
        $this->signIn();
        $this->get(route('admin.tours.index'))->assertOk()->assertSee('Show Photos (2)')->assertSee('Waterfall');
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => 1, 'remove_photo_ids' => [$photo->id], 'photos' => [
            ['file' => UploadedFile::fake()->image('new.jpg'), 'description' => 'Village trail'],
        ]])->assertRedirect();
        $this->assertSame(2, $tour->photos()->count());
        Storage::disk('local')->assertMissing([$photo->path, $photo->thumbnail_path]);
        $this->get(route('admin.tours.photos.show', [$tour, $photo, 'original']))->assertNotFound();
    }

    public function test_super_admin_can_create_edit_and_review_a_multi_location_tour(): void
    {
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $data['youtube_video_urls'] = ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'];

        $this->get(route('admin.tours.index'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.tours.store'), $data)->assertRedirect(route('admin.login'));
        $this->assertDatabaseCount('tours', 0);

        $this->signIn();
        $this->get(route('admin.tours.create'))->assertOk()->assertDontSee('Listing category type')->assertSee('Village coordinates')->assertSee('Cultural')
            ->assertDontSee('name="category_id"', false);
        $this->post(route('admin.tours.store'), $data)->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->assertSame('pending', $tour->status);
        $this->assertSame($data['youtube_video_urls'], $tour->youtube_video_urls);
        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee('Open on YouTube');
        $this->assertSame(['Cultural', 'Craft'], $tour->types);
        $this->assertSame(2, $tour->villages()->count());
        $this->assertSame(1, $tour->communities()->count());
        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee($data['name'])->assertSee($community->name);

        $this->post(route('admin.tours.approve', $tour), ['version' => 1])->assertRedirect();
        $this->assertSame('approved', $tour->fresh()->status);
        $this->post(route('admin.tours.deapprove', $tour), ['version' => 1])->assertConflict();
        $this->post(route('admin.tours.deapprove', $tour), ['version' => 2])->assertRedirect();
        $this->assertSame('deapproved', $tour->fresh()->status);
        $this->post(route('admin.tours.approve', $tour), ['version' => 3, 'status' => 'approved'])->assertStatus(422);
        $this->put(route('admin.tours.update', $tour), $data + ['version' => 3])->assertRedirect();
        $this->assertSame('pending', $tour->fresh()->status);
        $this->post(route('admin.tours.deactivate', $tour), ['version' => 4])->assertRedirect();
        $this->assertSame('deactivated', $tour->fresh()->status);
        $this->assertDatabaseCount('tour_reviews', 3);
        $this->get(route('admin.tours.edit', $tour))->assertOk();
        $this->post(route('admin.tours.approve', $tour), ['version' => 5])->assertConflict();
    }

    public function test_tour_rejects_invalid_selection_and_unexpected_fields(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $second->forceFill(['status' => 'retired'])->save();
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $data['types'] = ['Cultural', 'Unknown'];
        $this->post(route('admin.tours.store'), $data)->assertSessionHasErrors(['village_ids.1', 'types.1']);
        $data['village_ids'] = [$first->id];
        $data['types'] = ['Natural'];
        $this->post(route('admin.tours.store'), $data + ['status' => 'approved'])->assertStatus(422);
        $this->assertDatabaseCount('tours', 0);
    }

    public function test_tour_uses_selected_village_coordinates_without_separate_tour_coordinates(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second, Community::factory()->create());

        $this->get(route('admin.tours.create'))->assertOk()
            ->assertSee('data-latitude="19.161232"', false)
            ->assertSee('data-longitude="82.343855"', false)
            ->assertSee('data-latitude="18.8234538"', false)
            ->assertDontSee('name="latitude"', false)
            ->assertDontSee('Fetch coordinates');
        $this->post(route('admin.tours.store'), [...$data, 'latitude' => '-3'])->assertStatus(422);
        $this->post(route('admin.tours.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $tour = Tour::query()->firstOrFail();
        $this->get(route('admin.tours.show', $tour))->assertOk()
            ->assertSee('19.161232, 18.8234538')
            ->assertSee('82.343855, 82.1666042');
        $this->get(route('admin.tours.edit', $tour))->assertOk()->assertSee('Village coordinates')->assertDontSee('name="longitude"', false);
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => $tour->version, 'longitude' => '82.343855'])->assertStatus(422);
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => $tour->version])->assertRedirect()->assertSessionHasNoErrors();
    }

    public function test_approved_tour_returns_to_pending_after_edit_and_inactive_master_blocks_approval(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $this->post(route('admin.tours.store'), $data)->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $community->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.tours.approve', $tour), ['version' => 1])->assertConflict();
        $community->forceFill(['status' => 'active'])->save();
        $this->post(route('admin.tours.approve', $tour), ['version' => 1])->assertRedirect();
        $this->put(route('admin.tours.update', $tour), $data + ['version' => 2])->assertRedirect();
        $this->assertSame('pending', $tour->fresh()->status);
        $this->assertNull($tour->fresh()->reviewed_by);

        $this->post(route('admin.tours.approve', $tour), ['version' => 3])->assertRedirect();
        $this->assertSame('approved', $tour->fresh()->status);
    }

    public function test_tour_text_is_escaped_and_no_public_tour_route_exposes_pending_content(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $data['name'] = '<script>alert(1)</script>';
        $this->post(route('admin.tours.store'), $data)->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee('&lt;script&gt;', false)->assertDontSee($data['name'], false);
        $this->getJson('/api/v1/tours')->assertNotFound();
    }

    public function test_imported_pending_tour_requires_village_mapping_before_approval(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $this->post(route('admin.tours.store'), $data)->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $tour->villages()->detach();
        $tour->forceFill(['source_location' => 'Pottangi, Deomali and nearby villages'])->save();

        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee('Pottangi, Deomali and nearby villages');
        $this->post(route('admin.tours.approve', $tour), ['version' => 1])->assertConflict();
        $data['village_ids'] = [$first->id];
        $this->put(route('admin.tours.update', $tour), $data + ['version' => 1])->assertRedirect();
        $this->post(route('admin.tours.approve', $tour), ['version' => 2])->assertRedirect();
        $this->assertSame('approved', $tour->fresh()->status);
    }

    public function test_tour_villages_must_belong_to_selected_active_state_and_district(): void
    {
        $this->signIn();
        [$first, $second] = $this->villages();
        $category = Category::factory()->create(['name' => 'Service']);
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $otherDistrict = District::query()->create(['state_id' => $first->state_id, 'name' => 'Mayurbhanj']);
        $otherVillage = Village::factory()->create(['state_id' => $first->state_id, 'district_id' => $otherDistrict->id, 'state' => 'Odisha', 'district' => 'Mayurbhanj']);

        $this->get(route('admin.tours.create'))->assertOk()->assertSee('id="tour-state"', false)
            ->assertSee('id="tour-district"', false)->assertSee('data-district-id="'.$first->district_id.'"', false);
        $this->post(route('admin.tours.store'), [...$data, 'village_ids' => [$first->id, $otherVillage->id]])->assertSessionHasErrors('village_ids.1');
        $this->post(route('admin.tours.store'), [...$data, 'district_id' => $otherDistrict->id])->assertSessionHasErrors('village_ids.0');
        $this->post(route('admin.tours.store'), [...$data, 'state_id' => State::query()->where('name', 'Jharkhand')->value('id')])->assertSessionHasErrors('district_id');
        $otherDistrict->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.tours.store'), [...$data, 'district_id' => $otherDistrict->id, 'village_ids' => [$otherVillage->id]])->assertSessionHasErrors('district_id');
        $this->assertDatabaseCount('tours', 0);
    }
}
