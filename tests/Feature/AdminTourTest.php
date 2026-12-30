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
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$first->id, $second->id],
            'community_ids' => [$community->id],
            'types' => ['Cultural', 'Craft'],
        ];
    }

    public function test_only_tour_name_location_and_type_are_required_on_create_and_edit(): void
    {
        $this->signIn();
        Category::factory()->create(['name' => 'Service']);
        [$village] = $this->villages();
        $requiredFields = [
            'name' => 'Village nature trail',
            'state_id' => $village->state_id,
            'district_id' => $village->district_id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
            'types' => ['Cultural'],
        ];

        $this->post(route('admin.tours.store'), [])->assertSessionHasErrors(['name', 'state_id', 'district_id', 'village_ids', 'types']);
        $this->post(route('admin.tours.store'), $requiredFields)->assertRedirect()->assertSessionHasNoErrors();
        $tour = Tour::query()->firstOrFail();
        $this->assertNull($tour->short_description);
        $this->assertNull($tour->description);
        $this->assertSame([], $tour->communities()->pluck('communities.id')->all());

        $this->put(route('admin.tours.update', $tour), [...$requiredFields, 'name' => 'Updated nature trail', 'version' => 2])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('Updated nature trail', $tour->fresh()->name);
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

        $this->put(route('admin.tours.update', $tour), [...$data, 'youtube_video_urls' => ['https://www.youtube.com/shorts/dQw4w9WgXcQ'], 'version' => 2])->assertRedirect();
        $this->assertSame(['https://www.youtube.com/shorts/dQw4w9WgXcQ'], $tour->fresh()->youtube_video_urls);
        $this->put(route('admin.tours.update', $tour), [...$data, 'youtube_video_urls' => [], 'version' => 3])->assertRedirect();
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

        $this->get(route('admin.tours.create'))->assertOk()->assertSee('class="admin-multi-select-label">Enterprises</span>', false)
            ->assertDontSee('Enterprises (optional)')
            ->assertSee('Select enterprises')->assertDontSee('Villagers (optional)')->assertDontSee('Select villagers')
            ->assertSee('data-village-ids="'.$first->id.'"', false);
        $this->post(route('admin.tours.store'), [...$data, 'villager_ids' => 'invalid'])
            ->assertSessionHasErrors(['villager_ids' => 'The enterprises field must be an array.']);
        $this->post(route('admin.tours.store'), [...$data, 'villager_ids' => [$unrelated->id]])->assertSessionHasErrors('villager_ids');
        $this->assertDatabaseCount('tours', 0);
        $this->post(route('admin.tours.store'), [...$data, 'villager_ids' => [$matching->id, $alsoMatching->id]])->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->assertEqualsCanonicalizing([$matching->id, $alsoMatching->id], $tour->villagers()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee($matching->user->name);

        $this->get(route('admin.tours.edit', $tour))->assertOk()
            ->assertSee('class="admin-multi-select-label">Enterprises</span>', false)->assertSee('Select enterprises')
            ->assertDontSee('Enterprises (optional)')
            ->assertDontSee('Villagers (optional)')->assertDontSee('Select villagers')
            ->assertSee('value="'.$matching->id.'" checked', false);
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => 2])->assertRedirect();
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
        $this->assertLessThanOrEqual(200 * 1024, Storage::disk('local')->size($photo->path));
        $this->assertLessThanOrEqual(200 * 1024, Storage::disk('local')->size($photo->thumbnail_path));
        $pngPhoto = $tour->photos()->orderBy('id')->skip(1)->firstOrFail();
        $this->assertSame('image/jpeg', $pngPhoto->mime_type);
        $this->assertStringEndsWith('.jpg', $pngPhoto->path);
        $this->assertLessThanOrEqual(200 * 1024, Storage::disk('local')->size($pngPhoto->path));
        $this->get(route('admin.tours.photos.show', [$tour, $photo, 'original']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->withCookie('admin_token', 'invalid')->get(route('admin.tours.photos.show', [$tour, $photo, 'original']))->assertRedirect(route('admin.login'));
        $this->signIn();
        $this->get(route('admin.tours.index'))->assertOk()->assertSee('Show Photos (2)')->assertSee('Waterfall');
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => 2, 'remove_photo_ids' => [$photo->id], 'photos' => [
            ['file' => UploadedFile::fake()->image('new.jpg'), 'description' => 'Village trail'],
        ]])->assertRedirect();
        $this->assertSame(2, $tour->photos()->count());
        Storage::disk('local')->assertMissing([$photo->path, $photo->thumbnail_path]);
        $this->get(route('admin.tours.photos.show', [$tour, $photo, 'original']))->assertNotFound();
    }

    public function test_detailed_photo_is_recompressed_below_200_kb(): void
    {
        Storage::fake('local');
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second, Community::factory()->create());
        $source = imagecreatetruecolor(1200, 900);
        for ($y = 0; $y < 900; $y += 5) {
            for ($x = 0; $x < 1200; $x += 5) {
                $colour = imagecolorallocate($source, ($x * 29 + $y * 17) % 256, ($x * 11 + $y * 37) % 256, ($x * 43 + $y * 13) % 256);
                imagefilledrectangle($source, $x, $y, $x + 4, $y + 4, $colour);
            }
        }
        $path = tempnam(sys_get_temp_dir(), 'setu-photo-');
        imagejpeg($source, $path, 95);
        imagedestroy($source);
        $this->assertGreaterThan(200 * 1024, filesize($path));
        try {
            $this->post(route('admin.tours.store'), [...$data, 'photos' => [
                ['file' => new UploadedFile($path, 'detailed.jpg', 'image/jpeg', null, true)],
            ]])->assertRedirect()->assertSessionHasNoErrors();
        } finally {
            unlink($path);
        }
        $photo = Tour::query()->firstOrFail()->photos()->firstOrFail();
        $this->assertLessThanOrEqual(200 * 1024, Storage::disk('local')->size($photo->path));
        $this->assertLessThanOrEqual(200 * 1024, Storage::disk('local')->size($photo->thumbnail_path));
        $this->assertSame('image/jpeg', $photo->mime_type);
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
        $this->get(route('admin.tours.create'))->assertOk()->assertDontSee('Listing category type')->assertSee('Meeting / starting point')->assertSee('Cultural')
            ->assertDontSee('name="category_id"', false);
        $this->post(route('admin.tours.store'), $data)->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->assertSame('approved', $tour->status);
        $this->assertSame($data['youtube_video_urls'], $tour->youtube_video_urls);
        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee('Open on YouTube')->assertSee('Disapprove')->assertDontSee('Deapprove')->assertDontSee('>Delete</button>', false);
        $this->assertSame(['Cultural', 'Craft'], $tour->types);
        $this->assertSame(2, $tour->villages()->count());
        $this->assertSame(1, $tour->communities()->count());
        $this->get(route('admin.tours.show', $tour))->assertOk()->assertSee($data['name'])->assertSee($community->name);

        $this->post(route('admin.tours.approve', $tour), ['version' => 2])->assertConflict();
        $this->assertSame('approved', $tour->fresh()->status);
        $this->post(route('admin.tours.deapprove', $tour), ['version' => 1])->assertConflict();
        $this->post(route('admin.tours.deapprove', $tour), ['version' => 2])->assertRedirect();
        $this->assertSame('deapproved', $tour->fresh()->status);
        $this->post(route('admin.tours.approve', $tour), ['version' => 3, 'status' => 'approved'])->assertStatus(422);
        $this->put(route('admin.tours.update', $tour), $data + ['version' => 3])->assertRedirect();
        $this->assertSame('deapproved', $tour->fresh()->status);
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

    public function test_tour_saves_its_own_coordinates_and_keeps_village_locations(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second, Community::factory()->create());

        $this->get(route('admin.tours.create'))->assertOk()
            ->assertSee('data-latitude="19.161232"', false)
            ->assertSee('data-longitude="82.343855"', false)
            ->assertSee('data-latitude="18.8234538"', false)
            ->assertSee('name="latitude"', false)
            ->assertDontSee('Fetch coordinates');
        $this->post(route('admin.tours.store'), [...$data, 'latitude' => '-93'])->assertSessionHasErrors('latitude');
        $this->post(route('admin.tours.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $tour = Tour::query()->firstOrFail();
        $this->get(route('admin.tours.show', $tour))->assertOk()
            ->assertSee('19.161232, 18.8234538')
            ->assertSee('82.343855, 82.1666042');
        $this->get(route('admin.tours.edit', $tour))->assertOk()->assertSee('Meeting / starting point')->assertSee('name="longitude"', false);
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => $tour->version, 'longitude' => '182.343855'])->assertSessionHasErrors('longitude');
        $this->put(route('admin.tours.update', $tour), [...$data, 'version' => $tour->version])->assertRedirect()->assertSessionHasNoErrors();
    }

    public function test_admin_edit_keeps_tour_approval_and_inactive_master_blocks_reapproval(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $this->post(route('admin.tours.store'), $data)->assertRedirect();
        $tour = Tour::query()->firstOrFail();
        $this->post(route('admin.tours.deapprove', $tour), ['version' => 2])->assertRedirect();
        $community->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.tours.approve', $tour), ['version' => 3])->assertConflict();
        $community->forceFill(['status' => 'active'])->save();
        $this->post(route('admin.tours.approve', $tour), ['version' => 3])->assertRedirect();
        $this->put(route('admin.tours.update', $tour), $data + ['version' => 4])->assertRedirect();
        $this->assertSame('approved', $tour->fresh()->status);
        $this->assertNotNull($tour->fresh()->reviewed_by);

        $this->post(route('admin.tours.approve', $tour), ['version' => 5])->assertConflict();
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
        $admin = $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        [$first, $second] = $this->villages();
        $community = Community::factory()->create();
        $data = $this->details($category, $first, $second, $community);
        $tour = new Tour;
        $tour->fill([
            'category_id' => $category->id, 'name' => $data['name'],
            'short_description' => $data['short_description'],
            'description' => $data['description'], 'types' => $data['types'],
        ]);
        $tour->forceFill(['created_by' => $admin->id, 'source_location' => 'Pottangi, Deomali and nearby villages'])->save();
        $tour->communities()->attach($community);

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

    public function test_unmapped_tour_explains_why_approval_is_blocked_and_can_be_approved_after_mapping(): void
    {
        $admin = $this->signIn();
        $category = Category::factory()->create(['name' => 'Service']);
        $tour = new Tour;
        $tour->fill(['name' => 'Unmapped craft trail', 'short_description' => 'Village crafts', 'description' => 'Discover local craft traditions.', 'types' => ['Cultural'], 'category_id' => $category->id]);
        $tour->forceFill(['created_by' => $admin->id, 'status' => 'pending'])->save();
        $details = route('admin.tours.show', $tour);
        $this->get($details)->assertOk()->assertSee('Village mapping is missing.')
            ->assertSee('disabled>Approve</button>', false);
        $this->post(route('admin.tours.approve', $tour), ['version' => 1])->assertConflict()
            ->assertViewIs('admin.action-conflict')->assertSee('Select at least one village before approving this tour.')
            ->assertSee($details, false)->assertSee(route('admin.tours.edit', $tour), false)->assertDontSee('Something is broken');
        $this->assertSame('pending', $tour->fresh()->status);
        $this->assertSame(1, $tour->fresh()->version);
        $this->assertDatabaseCount('tour_reviews', 0);
        [$first, $second] = $this->villages();
        $this->put(route('admin.tours.update', $tour), [...$this->details($category, $first, $second, Community::factory()->create()), 'version' => 1])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->post(route('admin.tours.approve', $tour), ['version' => $tour->fresh()->version])->assertRedirect($details);
        $this->assertSame('approved', $tour->fresh()->status);
        $this->assertDatabaseCount('tour_reviews', 1);
    }
}
