<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\District;
use App\Models\Offering;
use App\Models\OfferingType;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminOfferingTest extends TestCase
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

    /** @return array{Category, OfferingType, Village, Village} */
    private function masters(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $attributes = ['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput'];

        return [Category::factory()->create(['name' => 'Service']), OfferingType::query()->create(['name' => 'Handloom']), Village::factory()->create($attributes), Village::factory()->create($attributes)];
    }

    /** @return array<string, mixed> */
    private function details(Category $category, OfferingType $type, Village $first, Village $second): array
    {
        return [
            'name' => 'Kotpad Handloom',
            'description' => 'Cotton textiles woven using natural dyes and local motifs.',
            'location_text' => 'Kotpad / Girla',
            'link' => 'https://example.org/handloom',
            'category_id' => $category->id,
            'offering_type_ids' => [$type->id],
            'state_id' => $first->state_id,
            'district_id' => $first->district_id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$first->id, $second->id],
        ];
    }

    public function test_only_name_state_district_village_and_type_are_required_on_create_and_edit(): void
    {
        $this->signIn();
        [, $type, $village] = $this->masters();
        $requiredFields = [
            'name' => 'Village craft offering',
            'offering_type_ids' => [$type->id],
            'state_id' => $village->state_id,
            'district_id' => $village->district_id,
            'village_ids' => [$village->id],
        ];

        $this->get(route('admin.offerings.create'))->assertOk()->assertDontSee('(optional)')
            ->assertDontSee('Listing location')->assertDontSee('name="latitude"', false)->assertDontSee('name="longitude"', false);
        $this->post(route('admin.offerings.store'), [])
            ->assertSessionHasErrors(['name', 'offering_type_ids', 'state_id', 'district_id', 'village_ids']);
        $this->post(route('admin.offerings.store'), $requiredFields)
            ->assertRedirect()->assertSessionHasNoErrors();

        $offering = Offering::query()->firstOrFail();
        $this->assertNull($offering->description);
        $this->assertNull($offering->location_text);
        $this->assertSame(0, $offering->photos()->count());
        $this->get(route('admin.offerings.edit', $offering))->assertOk()->assertDontSee('(optional)')
            ->assertDontSee('Listing location')->assertDontSee('name="latitude"', false)->assertDontSee('name="longitude"', false);

        $this->put(route('admin.offerings.update', $offering), [...$requiredFields, 'name' => 'Updated craft offering', 'version' => 2])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('Updated craft offering', $offering->fresh()->name);
    }

    public function test_admin_can_create_edit_and_review_multi_village_offering(): void
    {
        [$category, $type, $first, $second] = $this->masters();
        $data = $this->details($category, $type, $first, $second);
        $data['youtube_video_urls'] = ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'];
        $this->get(route('admin.offerings.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.offerings.store'), $data)->assertRedirect(route('admin.login'));
        $this->signIn();
        $villager = VillagerProfile::factory()->create(['village_id' => $first->id]);
        $data['villager_ids'] = [$villager->id];
        $this->get(route('admin.offerings.create'))->assertOk()->assertDontSee('name="category_id"', false)
            ->assertSee('id="offering-state"', false)->assertSee('id="offering-district"', false)
            ->assertSee('data-district-id="'.$first->district_id.'"', false)->assertSee('Handloom');
        $this->post(route('admin.offerings.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $offering = Offering::query()->firstOrFail();
        $this->assertSame('approved', $offering->status);
        $this->assertSame($data['youtube_video_urls'], $offering->youtube_video_urls);
        $this->assertSame('Kotpad / Girla', $offering->location_text);
        $this->assertSame(2, $offering->villages()->count());
        $this->assertSame([$villager->id], $offering->villagers()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.offerings.edit', $offering))->assertOk()->assertSee('value="'.$villager->id.'" checked', false);
        $this->get(route('admin.offerings.index'))->assertOk()->assertSee('Kotpad / Girla');
        $this->get(route('admin.offerings.show', $offering))->assertOk()->assertSee('https://example.org/handloom')->assertSee('Disapprove')->assertDontSee('Deapprove')->assertDontSee('>Delete</button>', false);

        $this->post(route('admin.offerings.approve', $offering), ['version' => 2])->assertConflict();
        $this->assertSame('approved', $offering->fresh()->status);
        $this->post(route('admin.offerings.deapprove', $offering), ['version' => 1])->assertConflict();
        $this->post(route('admin.offerings.deapprove', $offering), ['version' => 2])->assertRedirect();
        $this->put(route('admin.offerings.update', $offering), [...$data, 'version' => 3, 'location_text' => 'Kotpad market'])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('deapproved', $offering->fresh()->status);
        $this->assertSame('Kotpad market', $offering->fresh()->location_text);
        $this->post(route('admin.offerings.deactivate', $offering), ['version' => 4])->assertRedirect();
        $this->get(route('admin.offerings.edit', $offering))->assertOk();
        $this->assertDatabaseCount('offering_reviews', 3);
    }

    public function test_offering_rejects_mismatched_village_inactive_type_and_unexpected_input(): void
    {
        $this->signIn();
        [$category, $type, $first, $second] = $this->masters();
        $data = $this->details($category, $type, $first, $second);
        $otherDistrict = District::query()->create(['state_id' => $first->state_id, 'name' => 'Mayurbhanj']);
        $otherVillage = Village::factory()->create(['state_id' => $first->state_id, 'district_id' => $otherDistrict->id]);
        $this->post(route('admin.offerings.store'), [...$data, 'village_ids' => [$first->id, $otherVillage->id]])->assertSessionHasErrors('village_ids.1');
        $this->post(route('admin.offerings.store'), [...$data, 'link' => 'javascript:alert(1)'])->assertSessionHasErrors('link');
        $type->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.offerings.store'), $data)->assertSessionHasErrors('offering_type_ids.0');
        $this->post(route('admin.offerings.store'), $data + ['status' => 'approved'])->assertStatus(422);
        $this->assertDatabaseCount('offerings', 0);
    }

    public function test_approval_rechecks_active_villages(): void
    {
        $this->signIn();
        [$category, $type, $first, $second] = $this->masters();
        $this->post(route('admin.offerings.store'), $this->details($category, $type, $first, $second))->assertRedirect();
        $offering = Offering::query()->firstOrFail();
        $this->post(route('admin.offerings.deapprove', $offering), ['version' => 2])->assertRedirect();
        $second->forceFill(['status' => 'retired'])->save();
        $this->post(route('admin.offerings.approve', $offering), ['version' => 3])->assertConflict();
        $this->assertSame('deapproved', $offering->fresh()->status);
        $this->assertDatabaseCount('offering_reviews', 2);
    }

    public function test_offering_can_select_multiple_types_and_add_a_new_master_type_on_create_and_edit(): void
    {
        $this->signIn();
        [$category, $type, $first, $second] = $this->masters();
        $otherType = OfferingType::query()->create(['name' => 'Basketry']);
        $data = $this->details($category, $type, $first, $second);

        $this->post(route('admin.offerings.store'), [
            ...$data,
            'offering_type_ids' => [$type->id, $otherType->id],
            'new_offering_type_name' => 'Woodcraft',
        ])->assertRedirect()->assertSessionHasNoErrors();

        $offering = Offering::query()->firstOrFail();
        $this->assertEqualsCanonicalizing(['Handloom', 'Basketry', 'Woodcraft'], $offering->offeringTypes->pluck('name')->all());
        $this->get(route('admin.offerings.edit', $offering))->assertOk()->assertSee('Woodcraft');
        $this->get(route('admin.offerings.index'))->assertOk()->assertSee('Woodcraft');

        $this->put(route('admin.offerings.update', $offering), [
            ...$data,
            'version' => 2,
            'offering_type_ids' => [$otherType->id],
            'new_offering_type_name' => 'Pottery',
        ])->assertRedirect()->assertSessionHasNoErrors();

        $this->assertEqualsCanonicalizing(['Basketry', 'Pottery'], $offering->fresh()->offeringTypes->pluck('name')->all());
        $this->post(route('admin.offerings.approve', $offering), ['version' => 3])->assertConflict();
        $this->assertSame('approved', $offering->fresh()->status);
        $otherType->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.offerings.deapprove', $offering), ['version' => 3])->assertRedirect();
        $this->post(route('admin.offerings.approve', $offering), ['version' => 4])->assertConflict();
    }

    public function test_offering_photos_are_private_and_can_be_replaced(): void
    {
        Storage::fake('local');
        $this->signIn();
        [$category, $type, $first, $second] = $this->masters();
        $data = $this->details($category, $type, $first, $second);
        $this->post(route('admin.offerings.store'), [...$data, 'photos' => [
            ['file' => UploadedFile::fake()->image('craft.jpg'), 'description' => 'Craft work'],
            ['file' => UploadedFile::fake()->image('loom.png')],
        ]])->assertRedirect();
        $offering = Offering::query()->firstOrFail();
        [$photo, $otherPhoto] = $offering->photos()->get()->all();
        $this->get(route('admin.offerings.edit', $offering))->assertOk()->assertSee('Remove photo');
        $this->get(route('admin.offerings.index'))->assertOk()->assertSee('Show Photos (2)')->assertSee('Craft work');
        $this->get(route('admin.offerings.photos.show', [$offering, $photo, 'original']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->withCookie('admin_token', 'invalid')->get(route('admin.offerings.photos.show', [$offering, $photo, 'original']))->assertRedirect(route('admin.login'));
        $this->signIn();

        $this->put(route('admin.offerings.update', $offering), [...$data, 'version' => 2, 'remove_photo_ids' => [(string) $photo->id], 'existing_photo_descriptions' => [$otherPhoto->id => 'Updated loom'], 'photos' => [
            ['file' => UploadedFile::fake()->image('new.jpg'), 'description' => 'New craft'],
        ]])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseMissing('offering_photos', ['id' => $photo->id]);
        $this->assertSame('Updated loom', $otherPhoto->fresh()->description);
        $this->assertSame(2, $offering->photos()->count());
        Storage::disk('local')->assertMissing([$photo->path, $photo->thumbnail_path]);
        $this->get(route('admin.offerings.photos.show', [$offering, $photo, 'original']))->assertNotFound();
        $this->post(route('admin.offerings.store'), [...$data, 'name' => 'Other offering'])->assertRedirect();
        $otherOffering = Offering::query()->where('name', 'Other offering')->firstOrFail();
        $this->get(route('admin.offerings.photos.show', [$otherOffering, $otherPhoto, 'original']))->assertNotFound();
    }
}
