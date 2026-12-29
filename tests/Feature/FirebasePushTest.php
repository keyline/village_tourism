<?php

namespace Tests\Feature;

use App\Jobs\SendActivityPush;
use App\Models\Enquiry;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\ActivityNotifications;
use App\Services\AdminToken;
use App\Services\FirebaseAccessToken;
use App\Services\FirebaseMessaging;
use App\Services\PushDevices;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

class FirebasePushTest extends TestCase
{
    use RefreshDatabase;

    /** @return array{User, string} */
    private function device(): array
    {
        $user = User::factory()->create(['role' => 'tourist', 'is_active' => true]);
        DB::table('tourist_profiles')->insert(['user_id' => $user->id, 'phone' => '', 'address' => '', 'created_by' => $user->id, 'status' => 'active']);
        $hash = hash('sha256', 'test-session-'.$user->id);
        DB::table('tourist_sessions')->insert(['token_hash' => $hash, 'user_id' => $user->id, 'email' => $user->email, 'expires_at' => now()->addDay()]);
        app(PushDevices::class)->register($user, $hash, str_repeat('a', 64), str_repeat('a', 22), 'android');

        return [$user, $hash];
    }

    private function send(User $user): void
    {
        app(ActivityNotifications::class)->send($user, 'enquiry-replied', 'Private title', 'Private enquiry text', ['id' => 7]);
    }

    private function fakeFirebase(int $status = 200, array $body = ['name' => 'projects/setu-d74af/messages/test']): void
    {
        $this->mock(FirebaseAccessToken::class)->shouldReceive('get')->andReturn('test-oauth');
        Http::preventStrayRequests();
        Http::fake(['https://fcm.googleapis.com/v1/projects/setu-d74af/messages:send' => Http::response($body, $status)]);
    }

    private function runDelivery(): SendActivityPush
    {
        $job = new SendActivityPush(DB::table('push_deliveries')->sole()->id);
        $job->handle(app(PushDevices::class), app(FirebaseMessaging::class));

        return $job;
    }

    public function test_disabled_push_keeps_the_inbox_without_queuing_or_calling_firebase(): void
    {
        Queue::fake([SendActivityPush::class]);
        Http::preventStrayRequests();
        [$user] = $this->device();
        config()->set('services.firebase.enabled', false);
        $this->send($user);
        $this->assertDatabaseCount('notifications', 1);
        $this->assertDatabaseCount('push_deliveries', 0);
        Queue::assertNothingPushed();
        Http::assertNothingSent();
    }

    public function test_committed_notifications_queue_one_delivery_per_device_and_send_generic_payload_once(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $this->send($user);
        $this->assertDatabaseCount('push_deliveries', 1);
        Queue::assertPushed(SendActivityPush::class, 1);
        Queue::assertPushedOn('push', SendActivityPush::class);
        $this->fakeFirebase();
        $job = $this->runDelivery();
        $job->handle(app(PushDevices::class), app(FirebaseMessaging::class));
        Http::assertSentCount(1);
        $notificationId = DB::table('notifications')->sole()->id;
        $binding = DB::table('push_devices')->sole()->binding_id;
        Http::assertSent(fn (Request $request): bool => $request['message']['fid'] === str_repeat('a', 22)
            && $request['message']['data'] === ['notification_id' => $notificationId, 'binding_id' => $binding]
            && ! str_contains(json_encode($request->data()), 'Private')
            && $request->hasHeader('Authorization', 'Bearer test-oauth'));
        $this->assertNotNull(DB::table('push_deliveries')->sole()->sent_at);
    }

    public function test_admin_reply_push_shows_the_listing_and_saved_reply_preview(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        [$user] = $this->device();
        $enquiry = Enquiry::factory()->create([
            'tourist_profile_id' => DB::table('tourist_profiles')->where('user_id', $user->id)->value('id'),
            'listing_name' => 'Talamiting Waterfall',
        ]);
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->fakeFirebase();

        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin))
            ->post(route('admin.enquiries.reply', $enquiry), ['message' => 'Tested'])
            ->assertRedirect()->assertSessionHasNoErrors();
        $this->runDelivery();

        Http::assertSent(fn (Request $request): bool => $request['message']['notification'] === [
            'title' => 'Reply received', 'body' => 'Talamiting Waterfall: Tested',
        ] && $request['message']['data'] === [
            'notification_id' => DB::table('notifications')->sole()->id,
            'binding_id' => DB::table('push_devices')->sole()->binding_id,
        ]);
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'reply_message' => 'Tested', 'status' => 'replied']);
        $this->assertNotNull(DB::table('push_deliveries')->sole()->sent_at);
    }

    public function test_enterprise_reply_uses_the_same_push_preview_as_an_admin_reply(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $enquiry = Enquiry::factory()->create([
            'tourist_profile_id' => DB::table('tourist_profiles')->where('user_id', $user->id)->value('id'),
            'listing_name' => 'Village craft trail',
        ]);
        $host = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $enquiry->recipients()->attach($host);
        $this->fakeFirebase();

        $this->withToken(app(VillagerSession::class)->issue($host->phone))
            ->postJson('/api/v1/villager/enquiries/'.$enquiry->id.'/reply', ['message' => 'Please arrive at 10 am.'])
            ->assertOk();
        $this->runDelivery();

        Http::assertSent(fn (Request $request): bool => $request['message']['notification'] === [
            'title' => 'Reply received', 'body' => 'Village craft trail: Please arrive at 10 am.',
        ]);
        $this->assertDatabaseHas('enquiries', ['id' => $enquiry->id, 'replied_by' => $host->user_id, 'status' => 'replied']);
    }

    /** @return array<string, array{string, string, string}> */
    public static function replyPreviews(): array
    {
        return [
            'markup and whitespace' => ['<b>Craft &amp; heritage</b>', "<p>Meet &amp; explore.</p>\n<script>hidden()</script><p>Tomorrow at 10.</p>", 'Craft & heritage: Meet & explore. Tomorrow at 10.'],
            'long listing and reply' => [str_repeat('L', 100), str_repeat('R', 300), str_repeat('L', 80).'...: '.str_repeat('R', 140).'...'],
            'regional text' => ['Odisha trail', 'ନମସ୍କାର 🌿', 'Odisha trail: ନମସ୍କାର 🌿'],
            'missing listing name' => ['', 'Please arrive at 10 am.', 'Please arrive at 10 am.'],
            'empty formatted preview' => ['Village trail', '<script>hidden()</script>', 'Village trail: Open SETU to read the reply.'],
        ];
    }

    #[DataProvider('replyPreviews')]
    public function test_reply_previews_are_plain_text_and_bounded(string $listingName, string $reply, string $body): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $enquiry = Enquiry::factory()->create([
            'tourist_profile_id' => DB::table('tourist_profiles')->where('user_id', $user->id)->value('id'),
            'listing_name' => $listingName, 'reply_message' => $reply, 'status' => 'replied',
        ]);
        app(ActivityNotifications::class)->enquiryReplied($enquiry);
        $this->fakeFirebase();

        $this->runDelivery();

        Http::assertSent(fn (Request $request): bool => $request['message']['notification'] === ['title' => 'Reply received', 'body' => $body]);
    }

    public function test_a_notification_cannot_preview_another_tourists_reply(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $otherEnquiry = Enquiry::factory()->create(['status' => 'replied', 'reply_message' => 'Another account private reply']);
        app(ActivityNotifications::class)->send($user, 'enquiry-replied', 'Reply received', 'Village trail', ['id' => $otherEnquiry->id]);
        $this->fakeFirebase();

        $this->runDelivery();

        Http::assertSent(fn (Request $request): bool => $request['message']['notification'] === [
            'title' => 'SETU', 'body' => 'You have a new update. Open SETU to view it.',
        ] && ! str_contains(json_encode($request->data()), 'Another account private reply'));
    }

    public function test_a_pending_enquiry_does_not_expose_an_unpublished_reply_preview(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $enquiry = Enquiry::factory()->create([
            'tourist_profile_id' => DB::table('tourist_profiles')->where('user_id', $user->id)->value('id'),
            'status' => 'pending', 'reply_message' => 'Unpublished reply draft',
        ]);
        app(ActivityNotifications::class)->enquiryReplied($enquiry);
        $this->fakeFirebase();

        $this->runDelivery();

        Http::assertSent(fn (Request $request): bool => $request['message']['notification'] === [
            'title' => 'SETU', 'body' => 'You have a new update. Open SETU to view it.',
        ] && ! str_contains(json_encode($request->data()), 'Unpublished reply draft'));
    }

    public function test_transaction_rollback_removes_both_inbox_and_pending_deliveries_without_dispatch(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        DB::beginTransaction();
        $this->send($user);
        $this->assertDatabaseCount('push_deliveries', 1);
        Queue::assertNothingPushed();
        DB::rollBack();
        $this->assertDatabaseCount('notifications', 0);
        $this->assertDatabaseCount('push_deliveries', 0);
        Queue::assertNothingPushed();
    }

    public function test_database_queue_worker_delivers_a_committed_notification_using_the_real_job_pipeline(): void
    {
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $this->fakeFirebase();
        $this->send($user);
        $this->assertDatabaseCount('jobs', 1);
        $this->assertSame('push', DB::table('jobs')->sole()->queue);
        $this->artisan('queue:work', ['connection' => 'database', '--queue' => 'push', '--once' => true, '--tries' => 1, '--sleep' => 0])->assertExitCode(0);
        $this->assertDatabaseCount('jobs', 0);
        $this->assertNotNull(DB::table('push_deliveries')->sole()->sent_at);
        Http::assertSentCount(1);
    }

    public function test_scheduler_expires_old_unsent_deliveries_without_sending_them(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $this->send($user);
        $this->travel(25)->hours();
        app(PushDevices::class)->dispatchPending();
        $this->assertNotNull(DB::table('push_deliveries')->sole()->failed_at);
        Queue::assertPushed(SendActivityPush::class, 1);
    }

    /** @return array<string, array{string}> */
    public static function invalidBindings(): array
    {
        return ['revoked' => ['revoked'], 'expired' => ['expired'], 'inactive' => ['inactive'],
            'read' => ['read'], 'switched account' => ['switched'], 'changed role' => ['role'], 'stale' => ['stale']];
    }

    #[DataProvider('invalidBindings')]
    public function test_delivery_rechecks_account_session_binding_and_inbox_before_sending(string $reason): void
    {
        Queue::fake([SendActivityPush::class]);
        Http::preventStrayRequests();
        config()->set('services.firebase.enabled', true);
        [$user, $hash] = $this->device();
        $this->send($user);
        match ($reason) {
            'revoked' => DB::table('tourist_sessions')->where('token_hash', $hash)->delete(),
            'expired' => DB::table('tourist_sessions')->where('token_hash', $hash)->update(['expires_at' => now()->subMinute()]),
            'inactive' => $user->forceFill(['is_active' => false])->save(),
            'read' => DB::table('notifications')->update(['read_at' => now()]),
            'switched' => DB::table('push_devices')->update(['binding_id' => '00000000-0000-4000-8000-000000000001']),
            'role' => $user->forceFill(['role' => 'super_admin'])->save(),
            'stale' => $this->travel(25)->hours(),
        };
        $this->runDelivery();
        Http::assertNothingSent();
        $this->assertNotNull(DB::table('push_deliveries')->sole()->failed_at);
        Queue::assertPushed(SendActivityPush::class);
    }

    public function test_only_explicit_unregistered_response_removes_the_device(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $this->send($user);
        $this->fakeFirebase(404, ['error' => ['details' => [['@type' => 'type.googleapis.com/google.firebase.fcm.v1.FcmError', 'errorCode' => 'UNREGISTERED']]]]);
        $this->runDelivery();
        Http::assertSentCount(1);
        $this->assertDatabaseCount('push_devices', 0);
        $this->assertDatabaseCount('push_deliveries', 0);
        $this->assertDatabaseCount('notifications', 1);
    }

    public function test_authentication_error_preserves_devices_and_fails_only_the_delivery(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user] = $this->device();
        $this->send($user);
        $this->fakeFirebase(403, ['error' => ['message' => 'sensitive provider response', 'status' => 'PERMISSION_DENIED']]);
        $this->runDelivery();
        $this->assertDatabaseCount('push_devices', 1);
        $this->assertDatabaseCount('notifications', 1);
        $this->assertNotNull(DB::table('push_deliveries')->sole()->failed_at);
        Http::assertSentCount(1);
    }

    public function test_transient_error_can_retry_without_resending_an_already_successful_device(): void
    {
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.enabled', true);
        [$user, $hash] = $this->device();
        app(PushDevices::class)->register($user, $hash, str_repeat('b', 64), str_repeat('b', 22), 'ios');
        $this->send($user);
        $this->assertDatabaseCount('push_deliveries', 2);
        $this->mock(FirebaseAccessToken::class)->shouldReceive('get')->andReturn('test-oauth');
        Http::preventStrayRequests();
        Http::fake(['https://fcm.googleapis.com/v1/projects/setu-d74af/messages:send' => Http::sequence()
            ->push(['name' => 'sent-first'], 200)->push(['error' => ['status' => 'UNAVAILABLE']], 503)->push(['name' => 'sent-second'], 200)]);
        $ids = DB::table('push_deliveries')->orderBy('id')->pluck('id');
        $first = new SendActivityPush($ids[0]);
        $second = new SendActivityPush($ids[1]);
        $first->handle(app(PushDevices::class), app(FirebaseMessaging::class));
        try {
            $second->handle(app(PushDevices::class), app(FirebaseMessaging::class));
            $this->fail('A temporary Firebase error must be retried.');
        } catch (RuntimeException $exception) {
            $this->assertSame(503, $exception->getCode());
        }
        $first->handle(app(PushDevices::class), app(FirebaseMessaging::class));
        $second->handle(app(PushDevices::class), app(FirebaseMessaging::class));
        Http::assertSentCount(3);
        $this->assertSame(2, DB::table('push_deliveries')->whereNotNull('sent_at')->count());
        Queue::assertPushed(SendActivityPush::class, 2);
    }

    public function test_queue_outage_preserves_enquiry_notification_and_pending_delivery_for_scheduler(): void
    {
        config()->set('services.firebase.enabled', true);
        config()->set('services.firebase.queue_connection', 'not-configured');
        [$user] = $this->device();
        $this->send($user);
        $this->assertDatabaseCount('notifications', 1);
        $this->assertDatabaseCount('push_deliveries', 1);
        Queue::fake([SendActivityPush::class]);
        config()->set('services.firebase.queue_connection', 'database');
        app(PushDevices::class)->dispatchPending();
        Queue::assertPushed(SendActivityPush::class, 1);
    }

    public function test_missing_server_credentials_fail_without_exposing_private_details(): void
    {
        config()->set('services.firebase.credentials', null);
        $this->expectException(RuntimeException::class);
        $this->expectExceptionMessage('Firebase server credentials are not configured.');
        app(FirebaseAccessToken::class)->get();
    }

    public function test_google_auth_exchanges_server_credentials_over_https_and_caches_the_access_token(): void
    {
        $configPath = dirname(PHP_BINARY).'/extras/ssl/openssl.cnf';
        $options = ['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA];
        if (is_file($configPath)) {
            $options['config'] = $configPath;
        }
        $key = openssl_pkey_new($options);
        $this->assertNotFalse($key);
        openssl_pkey_export($key, $privateKey, null, $options);
        $file = tempnam(sys_get_temp_dir(), 'setu-test-firebase-');
        try {
            file_put_contents($file, json_encode(['type' => 'service_account', 'project_id' => 'setu-d74af',
                'client_email' => 'push-test@setu-d74af.iam.gserviceaccount.com', 'private_key' => $privateKey,
                'token_uri' => 'https://oauth2.googleapis.com/token'], JSON_THROW_ON_ERROR));
            config()->set('services.firebase.credentials', $file);
            Http::preventStrayRequests();
            Http::fake(['https://oauth2.googleapis.com/token' => Http::response(['access_token' => 'test-short-lived-access', 'expires_in' => 3600, 'token_type' => 'Bearer'])]);
            $tokens = app(FirebaseAccessToken::class);
            $this->assertSame('test-short-lived-access', $tokens->get());
            $this->assertSame('test-short-lived-access', $tokens->get());
            Http::assertSentCount(1);
            Http::assertSent(fn (Request $request): bool => $request->url() === 'https://oauth2.googleapis.com/token'
                && $request->method() === 'POST' && ! str_contains($request->body(), 'BEGIN PRIVATE KEY'));
        } finally {
            unlink($file);
        }
    }
}
