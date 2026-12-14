<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\ActivityNotifications;
use App\Services\ContentModules;
use App\Services\VillagerSession;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class ActivityNotificationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('tourist.otp_delivery', 'local');
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    /** @return array{string, int} */
    private function tourist(string $email = 'traveller@example.test'): array
    {
        $challenge = $this->postJson('/api/v1/tourist/otp', ['email' => $email])->assertOk()->json('data');
        $token = $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertOk()->json('data.token');
        $id = DB::table('tourist_profiles')->where('user_id', User::query()->where('email', strtolower(trim($email)))->value('id'))->value('id');

        return [$token, $id];
    }

    private function host(): VillagerProfile
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput']);

        return VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
    }

    private function listing(string $module, VillagerProfile $host, ?User $creator = null): Model
    {
        $class = ContentModules::MODELS[$module];
        $data = ['name' => 'Village craft trail'];
        if ($module !== 'attractions') {
            $data['category_id'] = Category::factory()->create()->id;
        }
        if ($module !== 'accommodations') {
            $data['description'] = 'Discover village heritage and meet local makers.';
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $data['short_description'] = 'Meet local makers';
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $data['types'] = ['Cultural'];
        }
        if ($module === 'events') {
            $data += ['time_mode' => 'dates', 'from_date' => '2027-02-01', 'to_date' => '2027-02-02'];
        }
        if ($module === 'accommodations') {
            $village = $host->village;
            $data += ['accommodation_type_id' => AccommodationType::query()->firstOrCreate(['name' => 'Homestay'])->id,
                'taluka_id' => Taluka::query()->firstOrCreate(['name' => 'Jeypore', 'state_id' => $village->state_id, 'district_id' => $village->district_id])->id];
        }
        if ($module === 'offerings') {
            $data['location_text'] = 'Village workshop';
        }
        if ($module === 'local-businesses') {
            $data += ['contact_person' => 'Artisan', 'contact_number' => '9876543210'];
        }
        $record = new $class;
        $record->fill($data);
        $record->forceFill(['status' => 'approved', 'created_by' => $creator?->id ?? $host->user_id])->save();
        $record->villages()->attach($host->village_id);
        $record->villagers()->attach($host->id);

        return $record;
    }

    private function alert(User $user, int $id = 1): string
    {
        app(ActivityNotifications::class)->send($user, 'enquiry-replied', 'Reply received', 'Village craft trail', ['id' => $id]);

        return $user->notifications()->latest('created_at')->latest('id')->firstOrFail()->id;
    }

    public function test_inbox_pagination_filter_and_read_state_are_private_and_persistent(): void
    {
        [$token] = $this->tourist();
        $user = User::query()->where('email', 'traveller@example.test')->firstOrFail();
        for ($i = 1; $i <= 22; $i++) {
            $this->alert($user, $i);
        }
        [$otherToken] = $this->tourist('other@example.test');
        $other = User::query()->where('email', 'other@example.test')->firstOrFail();
        $foreignId = $this->alert($other);
        $path = '/api/v1/tourist/notifications';
        $response = $this->withToken($token)->getJson($path)->assertOk()->assertJsonCount(20, 'data')
            ->assertJsonPath('unread_count', 22)->assertJsonPath('meta.total', 22)->assertJsonMissingPath('data.0.notifiable_id');
        $id = $response->json('data.0.id');
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));
        $this->getJson($path.'?page=2')->assertOk()->assertJsonCount(2, 'data');
        $this->postJson($path.'/'.$foreignId.'/read')->assertNotFound();
        $readAt = $this->postJson($path.'/'.$id.'/read')->assertOk()->assertJsonPath('unread_count', 21)->json('data.read_at');
        $this->travel(1)->minutes();
        $this->postJson($path.'/'.$id.'/read')->assertOk()->assertJsonPath('data.read_at', $readAt);
        $this->getJson($path.'?unread=1')->assertOk()->assertJsonPath('meta.total', 21)->assertJsonMissing(['id' => $id]);
        $this->postJson($path.'/read-all', ['notifiable_id' => $other->id])->assertUnprocessable();
        $this->postJson($path.'/read-all')->assertOk()->assertJsonPath('unread_count', 0);
        $this->getJson($path)->assertOk()->assertJsonPath('unread_count', 0);
        $this->withToken($otherToken)->getJson($path)->assertOk()->assertJsonPath('unread_count', 1);
        $this->getJson($path.'?unread=bad')->assertUnprocessable();
        $this->getJson($path.'?page=0')->assertUnprocessable();
        $this->withHeader('Authorization', '')->getJson($path)->assertUnauthorized();
        $this->travel(31)->days();
        $this->withToken($token)->getJson($path)->assertUnauthorized();
    }

    public function test_pending_villagers_can_read_application_reviews_and_unregistered_phones_have_an_empty_inbox(): void
    {
        $host = $this->host();
        $host->forceFill(['approval_status' => 'pending'])->save();
        $token = app(VillagerSession::class)->issue($host->phone);
        $host->forceFill(['approval_status' => 'approved'])->save();
        $this->withToken($token)->getJson('/api/v1/villager/notifications')->assertOk()
            ->assertJsonPath('data.0.kind', 'application-reviewed')->assertJsonPath('unread_count', 1);
        $host->forceFill(['approval_status' => 'pending'])->save();
        $this->getJson('/api/v1/villager/notifications')->assertOk()->assertJsonPath('unread_count', 1);
        $this->withToken(app(VillagerSession::class)->issue('9000000019'))->getJson('/api/v1/villager/notifications')
            ->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('unread_count', 0);
        $this->postJson('/api/v1/villager/notifications/read-all')->assertOk()->assertJsonPath('unread_count', 0);
        $this->postJson('/api/v1/villager/notifications/'.Str::uuid().'/read')->assertNotFound();
        $host->user->forceFill(['is_active' => false])->save();
        $this->withToken($token)->getJson('/api/v1/villager/notifications')->assertForbidden();
    }

    /** @return array<string, array{string}> */
    public static function modules(): array
    {
        return array_map(fn (string $module): array => [$module], array_keys(ContentModules::MODELS));
    }

    #[DataProvider('modules')]
    public function test_each_listing_review_notifies_only_the_owner_once_and_rolls_back_atomically(string $module): void
    {
        $host = $this->host();
        $other = $this->host();
        $record = $this->listing($module, $host);
        $record->villagers()->attach($other->id);
        $this->assertDatabaseCount('notifications', 0);
        $record->forceFill(['status' => 'deapproved'])->save();
        $this->assertDatabaseCount('notifications', 1);
        $alert = $host->user->notifications()->firstOrFail();
        $this->assertSame('Listing needs changes', $alert->data['title']);
        $this->assertSame(['id' => $record->id, 'module' => $module], $alert->data['target']);
        $this->assertSame(0, $other->user->notifications()->count());
        $record->forceFill(['name' => 'Renamed'])->save();
        $this->assertDatabaseCount('notifications', 1);
        try {
            DB::transaction(function () use ($record): void {
                $record->forceFill(['status' => 'approved'])->save();
                throw new \RuntimeException('Rollback review');
            });
        } catch (\RuntimeException) {
        }
        $this->assertDatabaseCount('notifications', 1);
        $this->assertSame('deapproved', $record->fresh()->status);
        $record->refresh()->forceFill(['status' => 'deactivated'])->save();
        $record->forceFill(['status' => 'approved'])->save();
        $this->assertDatabaseCount('notifications', 3);
        $this->assertSame(1, $host->user->notifications()->where('data->title', 'Listing reactivated')->count());
        $adminRecord = $this->listing($module, $host, User::factory()->create(['role' => 'super_admin']));
        $adminRecord->forceFill(['status' => 'deactivated'])->save();
        $this->assertDatabaseCount('notifications', 3);
    }

    public function test_enquiries_and_replies_notify_the_correct_accounts_without_exposing_private_text_or_duplicates(): void
    {
        $host = $this->host();
        $other = $this->host();
        $record = $this->listing('tours', $host);
        $record->villagers()->attach($other->id);
        [$token] = $this->tourist();
        $payload = ['name' => 'Mira', 'phone' => '', 'message' => 'Private traveller message', 'request_key' => str_repeat('a', 32)];
        $path = '/api/v1/tourist/listings/tours/'.$record->id.'/enquiries';
        $id = $this->withToken($token)->postJson($path, $payload)->assertCreated()->json('data.id');
        $this->postJson($path, $payload)->assertOk();
        $this->assertDatabaseCount('notifications', 1);
        $this->assertSame(0, $other->user->notifications()->count());
        $this->withToken(app(VillagerSession::class)->issue($host->phone))->getJson('/api/v1/villager/notifications')->assertOk()
            ->assertJsonPath('data.0.kind', 'enquiry-received')->assertJsonPath('data.0.target.id', $id)->assertDontSee('Private traveller message');
        $replyPath = '/api/v1/villager/enquiries/'.$id.'/reply';
        $this->postJson($replyPath, ['message' => 'Private host reply'])->assertOk();
        $this->postJson($replyPath, ['message' => 'Private host reply'])->assertOk();
        $this->assertDatabaseCount('notifications', 2);
        $this->withToken($token)->getJson('/api/v1/tourist/notifications')->assertOk()->assertJsonPath('data.0.kind', 'enquiry-replied')
            ->assertJsonPath('data.0.target.id', $id)->assertDontSee('Private host reply');
    }

    public function test_event_enquiry_and_host_reply_use_enquiry_notifications_once(): void
    {
        $host = $this->host();
        $other = $this->host();
        $event = $this->listing('events', $host);
        $event->villagers()->attach($other->id);
        [$token] = $this->tourist();
        $path = '/api/v1/tourist/listings/events/'.$event->id.'/enquiries';
        $data = ['name' => 'Mira', 'message' => 'Please tell me about step-free access.', 'request_key' => str_repeat('c', 32)];
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()->json('data.id');
        $this->postJson($path, $data)->assertOk();
        $this->assertDatabaseCount('notifications', 1);
        $this->assertFalse(Schema::hasTable('event_registrations'));
        $this->assertSame(0, $other->user->notifications()->count());
        $this->withToken(app(VillagerSession::class)->issue($host->phone))->getJson('/api/v1/villager/notifications')
            ->assertOk()->assertJsonPath('data.0.kind', 'enquiry-received')->assertDontSee('step-free access');
        $this->postJson('/api/v1/villager/enquiries/'.$id.'/reply', ['message' => 'The event is accessible. Please contact us for assistance.'])->assertOk();
        $this->withToken($token)->getJson('/api/v1/tourist/notifications')->assertOk()->assertJsonPath('data.0.kind', 'enquiry-replied')
            ->assertJsonPath('data.0.target.id', $id);
        $this->assertDatabaseCount('notifications', 2);
    }
}
