<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\District;
use App\Models\Enquiry;
use App\Models\Event;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Notifications\ActivityNotification;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Tests\TestCase;

class EventRegistrationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('tourist.otp_delivery', 'local');
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function host(): VillagerProfile
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['name' => 'Koraput', 'state_id' => $state->id]);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);

        return VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
    }

    private function event(VillagerProfile $host, ?User $creator = null): Event
    {
        $event = Event::query()->forceCreate([
            'category_id' => Category::factory()->create()->id, 'name' => 'Village festival', 'description' => 'Meet the community.',
            'types' => ['Cultural'], 'time_mode' => 'dates', 'from_date' => '2027-02-01', 'to_date' => '2027-02-02',
            'status' => 'approved', 'created_by' => $creator?->id ?? $host->user_id,
        ]);
        $event->villages()->attach($host->village_id);
        $event->villagers()->attach($host->id);

        return $event;
    }

    public function test_registration_schema_routes_and_admin_button_are_removed(): void
    {
        $event = $this->event($this->host());
        $this->assertFalse(Schema::hasTable('event_registrations'));
        $this->assertFalse(Schema::hasTable('event_registration_hosts'));
        $this->assertFalse(Schema::hasColumn('events', 'registration_closes_at'));

        $this->postJson('/api/v1/tourist/events/'.$event->id.'/registrations', ['name' => 'Mira'])->assertNotFound();
        foreach (['tourist', 'villager'] as $role) {
            $this->getJson('/api/v1/'.$role.'/registrations')->assertNotFound();
            $this->getJson('/api/v1/'.$role.'/registrations/123')->assertNotFound();
        }
        $this->get('/admin/event-registrations')->assertNotFound();
        $this->get('/admin/event-registrations/123')->assertNotFound();
        $this->getJson('/api/v1/tourist/listings/events/'.$event->id)->assertOk()
            ->assertJsonPath('data.can_enquire', true)
            ->assertJsonMissingPath('data.can_register')->assertJsonMissingPath('data.registration_closes_at');

        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->get(route('admin.events.show', $event))->assertOk()
            ->assertSee('Edit')->assertDontSee('View registrations')->assertDontSee('event-registrations');
        $this->get(route('home'))->assertOk()->assertDontSee('Event registrations');
    }

    public function test_upgrade_removes_registration_data_without_changing_events_enquiries_or_other_notifications(): void
    {
        foreach ([
            '2026_12_10_085236_create_event_registrations_table',
            '2026_12_10_094642_add_optional_registration_deadline_to_events',
            '2026_12_10_101520_add_message_to_event_registrations_table',
        ] as $migration) {
            (require database_path('migrations/'.$migration.'.php'))->up();
        }
        $host = $this->host();
        $event = $this->event($host);
        $enquiry = Enquiry::factory()->create(['module' => 'events', 'content_id' => $event->id]);
        $enquiryBefore = $enquiry->fresh()->getAttributes();
        $eventBefore = $event->fresh()->getAttributes();
        unset($eventBefore['registration_closes_at']);
        DB::table('events')->where('id', $event->id)->update(['registration_closes_at' => '2027-01-30 18:15:00']);
        $registrationId = DB::table('event_registrations')->insertGetId([
            'tourist_profile_id' => $enquiry->tourist_profile_id, 'event_id' => $event->id,
            'event_name' => $event->name, 'event_location' => 'Koraput, Odisha',
            'name' => 'Mira', 'email' => 'traveller@example.test', 'message' => 'Old attendee note',
        ]);
        DB::table('event_registration_hosts')->insert([
            'event_registration_id' => $registrationId, 'villager_profile_id' => $host->id,
        ]);
        $keptId = null;
        foreach (['registration-confirmed', 'registration-received', 'enquiry-received'] as $kind) {
            $id = (string) Str::uuid();
            DB::table('notifications')->insert([
                'id' => $id, 'type' => ActivityNotification::class,
                'notifiable_type' => User::class, 'notifiable_id' => $host->user_id,
                'data' => json_encode(['kind' => $kind]), 'created_at' => now(), 'updated_at' => now(),
            ]);
            if ($kind === 'enquiry-received') {
                $keptId = $id;
            }
        }

        $removal = require database_path('migrations/2026_12_11_111413_remove_event_registration_feature.php');
        $removal->up();
        $this->assertFalse(Schema::hasTable('event_registration_hosts'));
        $this->assertFalse(Schema::hasTable('event_registrations'));
        $this->assertFalse(Schema::hasColumn('events', 'registration_closes_at'));
        $this->assertSame($eventBefore, $event->fresh()->getAttributes());
        $this->assertSame($enquiryBefore, $enquiry->fresh()->getAttributes());
        $this->assertDatabaseCount('events', 1);
        $this->assertDatabaseCount('enquiries', 1);
        $this->assertDatabaseCount('notifications', 1);
        $this->assertDatabaseHas('notifications', ['id' => $keptId]);
        $removal->up();
        $this->assertDatabaseCount('events', 1);
        $this->assertDatabaseCount('enquiries', 1);
    }
}
