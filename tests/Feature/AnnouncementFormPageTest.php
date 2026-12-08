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
use App\Services\AdminToken;
use App\Services\AnnouncementAudience;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AnnouncementFormPageTest extends TestCase
{
    use RefreshDatabase;

    private function signIn(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    /** @return array<string, mixed> */
    private function details(): array
    {
        return [
            'title' => 'Village festival update',
            'message' => 'The village festival begins tomorrow morning.',
            'priority' => 'normal',
            'target_audiences' => ['all_users'],
            'sending_type' => 'send_now',
            'expires_at' => now('Asia/Kolkata')->addDays(3)->format('Y-m-d\TH:i'),
        ];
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

    public function test_only_super_admin_can_create_and_view_announcements(): void
    {
        $this->get(route('admin.announcements.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.announcements.store'), $this->details())->assertRedirect(route('admin.login'));

        $this->signIn();

        $this->get(route('admin.announcements.create'))->assertOk()
            ->assertSee('name="title"', false)->assertSee('name="message"', false)
            ->assertSee('Selected Users')->assertDontSee('Location-Based Villagers')->assertSee('Schedule for Later')
            ->assertSee('name="target_audiences[]"', false)
            ->assertSeeInOrder(['Notification Message', 'State', 'District', 'Village / Location', 'Event (optional)', 'Notification Priority', 'Target Audience'])
            ->assertSee('Notification Expiry Date &amp; Time', false);

        $this->post(route('admin.announcements.store'), $this->details())->assertRedirect()->assertSessionHasNoErrors();
        $announcement = Announcement::query()->firstOrFail();
        $this->assertSame('Active', $announcement->displayStatus());
        $this->get(route('admin.announcements.index'))->assertOk()->assertSee('Village festival update');
        $this->get(route('admin.announcements.show', $announcement))->assertOk()->assertSee('The village festival begins tomorrow morning.');
    }

    public function test_location_audience_and_schedule_are_validated_and_saved(): void
    {
        $this->signIn();
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
        $from = now('Asia/Kolkata')->addDays(2)->toDateString();
        $to = now('Asia/Kolkata')->addDays(3)->toDateString();
        $data = [
            ...$this->details(), 'target_audiences' => ['villagers'],
            'sending_type' => 'schedule_later', 'state_id' => $state->id, 'district_id' => $district->id,
            'village_ids' => [$village->id], 'from_date' => $from, 'to_date' => $to,
            'expires_at' => now('Asia/Kolkata')->addDays(4)->format('Y-m-d\TH:i'),
        ];

        $this->post(route('admin.announcements.store'), [...$data, 'district_id' => null])->assertSessionHasErrors('district_id');
        $this->post(route('admin.announcements.store'), [...$data, 'from_date' => now('Asia/Kolkata')->toDateString()])->assertSessionHasErrors('from_date');
        $this->post(route('admin.announcements.store'), [...$data, 'expires_at' => now('Asia/Kolkata')->addDays(2)->format('Y-m-d\TH:i')])->assertSessionHasErrors('expires_at');
        $this->post(route('admin.announcements.store'), $data)->assertRedirect()->assertSessionHasNoErrors();

        $announcement = Announcement::query()->firstOrFail();
        $this->assertSame('Scheduled', $announcement->displayStatus());
        $this->assertSame([$village->id], $announcement->villages->modelKeys());
        $this->assertSame($from, $announcement->starts_at->timezone('Asia/Kolkata')->toDateString());
    }

    public function test_selected_villagers_must_be_approved_and_active(): void
    {
        $this->signIn();
        $village = $this->village();
        $event = $this->approvedEvent($village);
        $approved = VillagerProfile::factory()->create(['approval_status' => 'approved', 'village_id' => $village->id]);
        $pending = VillagerProfile::factory()->create(['approval_status' => 'pending', 'village_id' => $village->id]);
        $outside = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $linked = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $linked->villages()->attach($village);
        $unrelatedEvent = $this->approvedEvent($this->village());
        $data = [...$this->details(), 'target_audiences' => ['selected_users'],
            'state_id' => $village->state_id, 'district_id' => $village->district_id, 'village_ids' => [$village->id]];

        $this->post(route('admin.announcements.store'), [...$data, 'target_audiences' => ['location_villagers']])->assertSessionHasErrors('target_audiences.0');
        $this->post(route('admin.announcements.store'), [...$data, 'village_ids' => [], 'selected_villager_ids' => [$approved->id]])->assertSessionHasErrors('village_ids');
        $this->post(route('admin.announcements.store'), [...$data, 'selected_villager_ids' => [$pending->id]])->assertSessionHasErrors('selected_villager_ids');
        $this->post(route('admin.announcements.store'), [...$data, 'selected_villager_ids' => [$outside->id]])->assertSessionHasErrors('selected_villager_ids');
        $this->post(route('admin.announcements.store'), [...$data, 'event_id' => $unrelatedEvent->id, 'selected_villager_ids' => [$approved->id]])->assertSessionHasErrors('event_id');
        $this->post(route('admin.announcements.store'), [...$data, 'event_id' => $event->id, 'selected_villager_ids' => [$approved->id]])->assertRedirect()->assertSessionHasNoErrors();
        $this->get(route('admin.announcements.create'))->assertOk()
            ->assertSee('data-village-ids="'.$village->id.'"', false)
            ->assertSee('data-village-select="village_ids"', false);
        $this->post(route('admin.announcements.store'), [...$data, 'selected_villager_ids' => [$approved->id, $linked->id]])->assertRedirect()->assertSessionHasNoErrors();
        $announcement = Announcement::query()->latest('id')->firstOrFail();
        $this->assertEqualsCanonicalizing([$approved->id, $linked->id], $announcement->selectedVillagers->modelKeys());
    }

    public function test_villager_feed_respects_audience_and_expiry(): void
    {
        $this->signIn();
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
        $profile = VillagerProfile::factory()->create(['approval_status' => 'approved', 'village_id' => $village->id]);
        $token = app(VillagerSession::class)->issue($profile->phone);
        $this->getJson(route('api.v1.villager.announcements.index'))->assertUnauthorized();

        $this->post(route('admin.announcements.store'), $this->details())->assertRedirect();
        $this->post(route('admin.announcements.store'), [...$this->details(), 'title' => 'Tourist only', 'target_audiences' => ['tourists']])->assertRedirect();
        $this->post(route('admin.announcements.store'), [...$this->details(), 'title' => 'Village update', 'target_audiences' => ['villagers', 'tourists'],
            'state_id' => $state->id, 'district_id' => $district->id, 'village_ids' => [$village->id]])->assertRedirect()->assertSessionHasNoErrors();

        $this->withToken($token)->getJson(route('api.v1.villager.announcements.index'))->assertOk()
            ->assertJsonCount(2, 'data')->assertJsonFragment(['title' => 'Village update'])->assertJsonMissing(['title' => 'Tourist only']);

        $this->travel(4)->days();
        $this->withToken($token)->getJson(route('api.v1.villager.announcements.index'))->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_selected_villager_feed_excludes_other_approved_villagers(): void
    {
        $this->signIn();
        $village = $this->village();
        $event = $this->approvedEvent($village);
        $selected = VillagerProfile::factory()->create(['approval_status' => 'approved', 'village_id' => $village->id]);
        $other = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->post(route('admin.announcements.store'), [
            ...$this->details(), 'title' => 'Selected update', 'target_audiences' => ['selected_users'],
            'state_id' => $village->state_id, 'district_id' => $village->district_id, 'village_ids' => [$village->id],
            'event_id' => $event->id, 'selected_villager_ids' => [$selected->id],
        ])->assertRedirect()->assertSessionHasNoErrors();

        $this->withToken(app(VillagerSession::class)->issue($selected->phone))
            ->getJson(route('api.v1.villager.announcements.index'))->assertOk()->assertJsonCount(1, 'data');
        $this->withToken(app(VillagerSession::class)->issue($other->phone))
            ->getJson(route('api.v1.villager.announcements.index'))->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_scheduled_announcement_appears_only_during_its_date_range(): void
    {
        $this->signIn();
        $profile = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $data = [
            ...$this->details(), 'sending_type' => 'schedule_later',
            'from_date' => now('Asia/Kolkata')->addDays(2)->toDateString(),
            'to_date' => now('Asia/Kolkata')->addDays(3)->toDateString(),
            'expires_at' => now('Asia/Kolkata')->addDays(4)->format('Y-m-d\TH:i'),
        ];
        $this->post(route('admin.announcements.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $announcement = Announcement::query()->firstOrFail();
        $audience = app(AnnouncementAudience::class);

        $this->assertFalse($audience->forVillager($profile)->exists());
        $this->travelTo($announcement->starts_at->copy()->addHour());
        $this->assertTrue($audience->forVillager($profile)->exists());
        $this->travelTo($announcement->ends_at->copy()->addSecond());
        $this->assertFalse($audience->forVillager($profile)->exists());
    }
}
