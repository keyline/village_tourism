<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\District;
use App\Models\Event;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class AdminEventTest extends TestCase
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

    /** @return array{Village, Village} */
    private function villages(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $attributes = ['state_id' => $state->id, 'district_id' => $district->id, 'state' => $state->name, 'district' => $district->name];

        return [Village::factory()->create($attributes), Village::factory()->create($attributes)];
    }

    /** @return array<string, mixed> */
    private function details(Category $category, Village $first, Village $second): array
    {
        return [
            'name' => 'Parab Festival',
            'description' => 'Community music, dance and crafts across Koraput.',
            'category_id' => $category->id,
            'state_id' => $first->state_id,
            'district_id' => $first->district_id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$first->id, $second->id],
            'types' => ['Festival', 'Cultural Event'],
            'time_mode' => 'months',
            'from_month' => '12',
            'to_month' => '2',
            'contact_number' => '9876543210',
            'email' => 'events@example.org',
            'website' => 'https://example.org/festival',
        ];
    }

    public function test_only_event_name_location_and_type_are_required_on_create_and_edit(): void
    {
        $this->signIn();
        Category::factory()->create(['name' => 'Event']);
        [$village] = $this->villages();
        $requiredFields = [
            'name' => 'Village celebration',
            'state_id' => $village->state_id,
            'district_id' => $village->district_id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
            'types' => ['Festival'],
        ];

        $this->get(route('admin.events.create'))->assertOk()->assertSee('Event name *')->assertDontSee('(optional)');
        $this->post(route('admin.events.store'), [])
            ->assertSessionHasErrors(['name', 'state_id', 'district_id', 'village_ids', 'types']);
        $this->post(route('admin.events.store'), $requiredFields)
            ->assertRedirect()->assertSessionHasNoErrors();

        $event = Event::query()->firstOrFail();
        $this->assertNull($event->description);
        $this->assertNull($event->time_mode);
        $this->assertSame('Not set', $event->timeLabel());
        $this->get(route('admin.events.edit', $event))->assertOk()->assertDontSee('(optional)');

        $this->put(route('admin.events.update', $event), [...$requiredFields, 'name' => 'Updated celebration', 'version' => 2])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('Updated celebration', $event->fresh()->name);

        $this->put(route('admin.events.update', $event), [...$requiredFields, 'name' => 'Updated celebration', 'time_mode' => 'dates', 'version' => 3])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('Not set', $event->fresh()->timeLabel());
    }

    public function test_admin_can_create_review_and_edit_month_only_event(): void
    {
        $category = Category::factory()->create(['name' => 'Event']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second);
        $data['youtube_video_urls'] = ['https://www.youtube.com/watch?v=dQw4w9WgXcQ'];
        $this->get(route('admin.events.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.events.store'), $data)->assertRedirect(route('admin.login'));
        $this->signIn();
        $villager = VillagerProfile::factory()->create(['village_id' => $first->id]);
        $data['villager_ids'] = [$villager->id];
        $this->get(route('admin.events.create'))->assertOk()->assertDontSee('name="category_id"', false)->assertSee('Months only (no date or year)')->assertSee('Festival');
        $this->post(route('admin.events.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $event = Event::query()->firstOrFail();
        $this->assertSame('approved', $event->status);
        $this->assertSame($data['youtube_video_urls'], $event->youtube_video_urls);
        $this->assertSame('December – February', $event->timeLabel());
        $this->assertNull($event->from_date);
        $this->assertSame(2, $event->villages()->count());
        $this->assertSame([$villager->id], $event->villagers()->pluck('villager_profiles.id')->all());
        $this->get(route('admin.events.edit', $event))->assertOk()->assertSee('value="'.$villager->id.'" checked', false);
        $this->get(route('admin.events.index'))->assertOk()->assertSee('December – February');
        $this->get(route('admin.events.show', $event))->assertOk()->assertSee('events@example.org')->assertSee('Disapprove')->assertDontSee('Deapprove')->assertDontSee('>Delete</button>', false);

        $this->post(route('admin.events.approve', $event), ['version' => 2])->assertConflict();
        $this->assertSame('approved', $event->fresh()->status);
        $this->post(route('admin.events.deapprove', $event), ['version' => 1])->assertConflict();
        $this->post(route('admin.events.deapprove', $event), ['version' => 2])->assertRedirect();
        $dateData = collect($data)->except(['from_month', 'to_month'])->all();
        $this->put(route('admin.events.update', $event), [
            ...$dateData, 'version' => 3, 'time_mode' => 'dates', 'from_date' => '2027-03-12', 'to_date' => '2027-03-14',
        ])->assertRedirect()->assertSessionHasNoErrors();
        $event->refresh();
        $this->assertSame('deapproved', $event->status);
        $this->assertSame('12 Mar 2027 – 14 Mar 2027', $event->timeLabel());
        $this->assertNull($event->from_month);
        $this->post(route('admin.events.deactivate', $event), ['version' => 4])->assertRedirect();
        $this->get(route('admin.events.edit', $event))->assertOk();
        $this->assertDatabaseCount('event_reviews', 3);
    }

    public function test_removed_registration_controls_are_absent_and_deadline_input_is_rejected(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second);
        $this->post(route('admin.events.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $event = Event::query()->firstOrFail();
        $this->get(route('admin.events.edit', $event))->assertOk()->assertDontSee('Registration closes on');
        $this->put(route('admin.events.update', $event), [...$data, 'version' => $event->version])->assertRedirect()->assertSessionHasNoErrors();
        $this->get(route('admin.events.show', $event))->assertOk()->assertDontSee('View registrations');
        $this->post(route('admin.events.store'), [...$data, 'registration_closes_at' => '2027-01-30T23:45'])->assertUnprocessable();
    }

    public function test_event_rejects_invalid_time_location_and_unexpected_fields(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second);
        $otherDistrict = District::query()->create(['state_id' => $first->state_id, 'name' => 'Mayurbhanj']);
        $otherVillage = Village::factory()->create(['state_id' => $first->state_id, 'district_id' => $otherDistrict->id]);
        $this->post(route('admin.events.store'), [...$data, 'village_ids' => [$first->id, $otherVillage->id], 'types' => ['Unknown'], 'from_month' => 13])
            ->assertSessionHasErrors(['village_ids.1', 'types.0', 'from_month']);
        $dateData = collect($data)->except(['from_month', 'to_month'])->all();
        $this->post(route('admin.events.store'), [...$dateData, 'time_mode' => 'dates', 'from_date' => '2027-03-15', 'to_date' => '2027-03-12'])
            ->assertSessionHasErrors(['from_date', 'to_date']);
        $this->post(route('admin.events.store'), $data + ['status' => 'approved'])->assertStatus(422);
        $this->assertDatabaseCount('events', 0);
    }

    public function test_event_cannot_be_approved_when_its_village_is_inactive(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event']);
        [$first, $second] = $this->villages();
        $this->post(route('admin.events.store'), $this->details($category, $first, $second))->assertRedirect();
        $event = Event::query()->firstOrFail();
        $this->post(route('admin.events.deapprove', $event), ['version' => 2])->assertRedirect();
        $second->forceFill(['status' => 'retired'])->save();

        $this->post(route('admin.events.approve', $event), ['version' => 3])->assertConflict();
        $this->assertSame('deapproved', $event->fresh()->status);
        $this->assertDatabaseCount('event_reviews', 2);
    }

    public function test_event_photos_are_private_and_can_be_removed_on_edit(): void
    {
        Storage::fake('local');
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Event']);
        [$first, $second] = $this->villages();
        $data = $this->details($category, $first, $second);
        $this->post(route('admin.events.store'), [...$data, 'photos' => [
            ['file' => UploadedFile::fake()->image('first.jpg'), 'description' => 'Performers'],
            ['file' => UploadedFile::fake()->image('second.png')],
        ]])->assertRedirect();
        $event = Event::query()->firstOrFail();
        [$photo, $otherPhoto] = $event->photos()->get()->all();
        $this->get(route('admin.events.edit', $event))->assertOk()->assertSee('Remove photo');
        Storage::disk('local')->assertExists([$photo->path, $photo->thumbnail_path]);
        $this->get(route('admin.events.index'))->assertOk()->assertSee('Show Photos (2)')->assertSee('Performers');
        $this->get(route('admin.events.photos.show', [$event, $photo, 'original']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->get(route('admin.events.photos.show', [$event, $photo, 'thumbnail']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->withCookie('admin_token', 'invalid')->get(route('admin.events.photos.show', [$event, $photo, 'original']))->assertRedirect(route('admin.login'));
        $this->signIn();
        $this->put(route('admin.events.update', $event), [...$data, 'version' => 2, 'remove_photo_ids' => [(string) $photo->id], 'existing_photo_descriptions' => [$otherPhoto->id => 'New caption'], 'photos' => [
            ['file' => UploadedFile::fake()->image('replacement.jpg'), 'description' => 'New performance'],
        ]])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseMissing('event_photos', ['id' => $photo->id]);
        $this->assertSame('New caption', $otherPhoto->fresh()->description);
        $this->assertSame(2, $event->photos()->count());
        $this->assertDatabaseHas('event_photos', ['event_id' => $event->id, 'description' => 'New performance']);
        Storage::disk('local')->assertMissing([$photo->path, $photo->thumbnail_path]);
        $this->get(route('admin.events.photos.show', [$event, $photo, 'original']))->assertNotFound();
        $this->post(route('admin.events.store'), [...$data, 'name' => 'Other event'])->assertRedirect();
        $otherEvent = Event::query()->where('name', 'Other event')->firstOrFail();
        $this->get(route('admin.events.photos.show', [$otherEvent, $otherPhoto, 'original']))->assertNotFound();
    }
}
