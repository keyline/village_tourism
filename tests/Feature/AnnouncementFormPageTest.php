<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\Category;
use App\Models\District;
use App\Models\Event;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AnnouncementAudience;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class AnnouncementFormPageTest extends TestCase
{
    use RefreshDatabase;

    /**
     * @param  array<string, mixed>  $attributes
     * @param  list<int>  $villageIds
     * @param  list<int>  $selectedVillagerIds
     */
    private function createAnnouncement(array $attributes = [], array $villageIds = [], array $selectedVillagerIds = []): Announcement
    {
        $announcement = Announcement::factory()->create($attributes);
        $announcement->villages()->sync($villageIds);
        $announcement->selectedVillagers()->sync($selectedVillagerIds);

        return $announcement;
    }

    private function approvedEvent(Village $village): Event
    {
        $event = new Event;
        $event->fill([
            'category_id' => Category::query()->firstOrCreate(['name' => 'Event'])->id,
            'name' => 'Village festival',
            'description' => 'A local festival.',
            'types' => ['Festival'],
            'time_mode' => 'months',
            'from_month' => 12,
            'to_month' => 12,
        ]);
        $event->forceFill(['status' => 'approved', 'created_by' => User::factory()->create()->id])->save();
        $event->villages()->attach($village);

        return $event;
    }

    private function village(): Village
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);

        return Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
    }

    public function test_admin_announcement_pages_and_actions_are_not_available(): void
    {
        $announcement = Announcement::factory()->create();

        foreach (['index', 'create', 'store', 'show'] as $action) {
            $this->assertFalse(Route::has('admin.announcements.'.$action));
        }

        $this->get('/admin/announcements')->assertNotFound();
        $this->get('/admin/announcements/create')->assertNotFound();
        $this->post('/admin/announcements', ['title' => 'Hidden announcement'])->assertNotFound();
        $this->get('/admin/announcements/'.$announcement->id)->assertNotFound();
        $this->assertDatabaseCount('announcements', 1);
    }

    public function test_villager_feed_respects_audience_and_expiry(): void
    {
        $village = $this->village();
        $profile = VillagerProfile::factory()->create(['approval_status' => 'approved', 'village_id' => $village->id]);
        $token = app(VillagerSession::class)->issue($profile->phone);
        $this->getJson(route('api.v1.villager.announcements.index'))->assertUnauthorized();

        $this->createAnnouncement(['title' => 'All users', 'target_audiences' => ['all_users'], 'expires_at' => now()->addDays(3)]);
        $this->createAnnouncement(['title' => 'Tourist only', 'target_audiences' => ['tourists'], 'expires_at' => now()->addDays(3)]);
        $this->createAnnouncement([
            'title' => 'Village update', 'target_audiences' => ['villagers', 'tourists'],
            'state_id' => $village->state_id, 'district_id' => $village->district_id, 'expires_at' => now()->addDays(3),
        ], [$village->id]);

        $this->withToken($token)->getJson(route('api.v1.villager.announcements.index'))->assertOk()
            ->assertJsonCount(2, 'data')->assertJsonFragment(['title' => 'Village update'])->assertJsonMissing(['title' => 'Tourist only']);

        $this->travel(4)->days();
        $this->withToken($token)->getJson(route('api.v1.villager.announcements.index'))->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_existing_audience_values_display_enterprise_labels_without_changing_stored_values(): void
    {
        $announcement = $this->createAnnouncement([
            'target_audiences' => ['villagers', 'location_villagers'],
        ]);

        $this->assertSame('Enterprises, Location-Based Enterprises', $announcement->audienceLabel());
        $this->assertSame(['villagers', 'location_villagers'], $announcement->fresh()->target_audiences);
    }

    public function test_selected_villager_feed_excludes_other_approved_villagers(): void
    {
        $village = $this->village();
        $event = $this->approvedEvent($village);
        $selected = VillagerProfile::factory()->create(['approval_status' => 'approved', 'village_id' => $village->id]);
        $other = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->createAnnouncement([
            'title' => 'Selected update', 'target_audiences' => ['selected_users'],
            'state_id' => $village->state_id, 'district_id' => $village->district_id,
            'event_id' => $event->id, 'expires_at' => now()->addDays(3),
        ], [$village->id], [$selected->id]);

        $this->withToken(app(VillagerSession::class)->issue($selected->phone))
            ->getJson(route('api.v1.villager.announcements.index'))->assertOk()->assertJsonCount(1, 'data');
        $this->withToken(app(VillagerSession::class)->issue($other->phone))
            ->getJson(route('api.v1.villager.announcements.index'))->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_scheduled_announcement_appears_only_during_its_date_range(): void
    {
        $profile = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $announcement = $this->createAnnouncement([
            'target_audiences' => ['all_users'],
            'sending_type' => 'schedule_later',
            'starts_at' => now('Asia/Kolkata')->addDays(2)->startOfDay()->utc(),
            'ends_at' => now('Asia/Kolkata')->addDays(3)->endOfDay()->utc(),
            'expires_at' => now('Asia/Kolkata')->addDays(4)->utc(),
        ]);
        $audience = app(AnnouncementAudience::class);

        $this->assertFalse($audience->forVillager($profile)->exists());
        $this->travelTo($announcement->starts_at->copy()->addHour());
        $this->assertTrue($audience->forVillager($profile)->exists());
        $this->travelTo($announcement->ends_at->copy()->addSecond());
        $this->assertFalse($audience->forVillager($profile)->exists());
    }
}
