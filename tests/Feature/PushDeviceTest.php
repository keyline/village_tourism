<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class PushDeviceTest extends TestCase
{
    use RefreshDatabase;

    /** @return array{string, User} */
    private function tourist(string $email = 'traveller@example.test'): array
    {
        config()->set('tourist.otp_delivery', 'local');
        $challenge = $this->postJson('/api/v1/tourist/otp', ['email' => $email])->assertOk()->json('data');
        $token = $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])
            ->assertOk()->json('data.token');

        return [$token, User::query()->where('email', $email)->firstOrFail()];
    }

    /** @return array{installation_key: string, fid: string, platform: string} */
    private function device(string $letter = 'a'): array
    {
        return ['installation_key' => str_repeat($letter, 64), 'fid' => str_repeat($letter, 22), 'platform' => 'android'];
    }

    public function test_registration_is_authenticated_idempotent_and_supports_multiple_devices(): void
    {
        $path = '/api/v1/tourist/push-device';
        $this->putJson($path, $this->device())->assertUnauthorized();
        [$token, $user] = $this->tourist();
        $binding = $this->withToken($token)->putJson($path, $this->device())->assertOk()->assertJsonPath('data.registered', true)
            ->assertHeader('Cache-Control', 'no-store, private')->json('data.binding_id');
        $this->putJson($path, $this->device())->assertOk()->assertJsonPath('data.binding_id', $binding);
        $this->putJson($path, $this->device('b') + [])->assertOk();
        $this->assertDatabaseCount('push_devices', 2);
        $this->assertDatabaseHas('push_devices', ['user_id' => $user->id, 'installation_hash' => hash('sha256', str_repeat('a', 64))]);
        $this->assertDatabaseMissing('push_devices', ['installation_hash' => str_repeat('a', 64)]);
        $this->withToken($token)->putJson('/api/v1/villager/push-device', $this->device())->assertUnauthorized();
    }

    public function test_another_account_cannot_hijack_or_remove_a_device_without_its_installation_secret(): void
    {
        [$token] = $this->tourist();
        $path = '/api/v1/tourist/push-device';
        $this->withToken($token)->putJson($path, $this->device())->assertOk();
        [$otherToken] = $this->tourist('other@example.test');
        $this->withToken($otherToken)->putJson($path, array_replace($this->device(), ['installation_key' => str_repeat('b', 64)]))->assertConflict();
        $this->deleteJson($path, ['installation_key' => str_repeat('a', 64)])->assertOk();
        $this->assertDatabaseCount('push_devices', 1);
        $this->withToken($token)->deleteJson($path, ['installation_key' => str_repeat('a', 64)])->assertOk();
        $this->assertDatabaseCount('push_devices', 0);
    }

    public function test_account_switch_rotates_binding_and_late_logout_cannot_remove_new_account_device(): void
    {
        [$token] = $this->tourist();
        $path = '/api/v1/tourist/push-device';
        $old = $this->withToken($token)->putJson($path, $this->device())->assertOk()->json('data.binding_id');
        [$otherToken, $other] = $this->tourist('other@example.test');
        $new = $this->withToken($otherToken)->putJson($path, $this->device())->assertOk()->json('data.binding_id');
        $this->assertNotSame($old, $new);
        $this->withToken($token)->deleteJson('/api/v1/tourist/session')->assertOk();
        $this->assertDatabaseHas('push_devices', ['user_id' => $other->id, 'binding_id' => $new]);
        $this->withToken($otherToken)->deleteJson('/api/v1/tourist/session')->assertOk();
        $this->assertDatabaseCount('push_devices', 0);
    }

    /** @return array<string, array{array<string, mixed>}> */
    public static function invalidDevices(): array
    {
        return [
            'missing fields' => [[]],
            'invalid installation secret' => [['installation_key' => 'short', 'fid' => str_repeat('a', 22), 'platform' => 'android']],
            'invalid registration' => [['installation_key' => str_repeat('a', 64), 'fid' => '../invalid', 'platform' => 'android']],
            'unsupported platform' => [['installation_key' => str_repeat('a', 64), 'fid' => str_repeat('a', 22), 'platform' => 'web']],
            'foreign user' => [['installation_key' => str_repeat('a', 64), 'fid' => str_repeat('a', 22), 'platform' => 'android', 'user_id' => 99]],
        ];
    }

    #[DataProvider('invalidDevices')]
    public function test_invalid_device_input_returns_422_without_writing(array $payload): void
    {
        [$token] = $this->tourist();
        $this->withToken($token)->putJson('/api/v1/tourist/push-device', $payload)->assertUnprocessable();
        $this->assertDatabaseCount('push_devices', 0);
    }

    public function test_pending_villagers_can_register_and_phones_without_profiles_can_continue_without_registration(): void
    {
        config()->set('admin.jwt_key', str_repeat('k', 64));
        $emptyToken = app(VillagerSession::class)->issue('9000000019');
        $this->withToken($emptyToken)->putJson('/api/v1/villager/push-device', $this->device())->assertOk()
            ->assertJsonPath('data.registered', false);
        $host = VillagerProfile::factory()->create(['approval_status' => 'pending']);
        $token = app(VillagerSession::class)->issue($host->phone);
        $this->withToken($token)->putJson('/api/v1/villager/push-device', array_replace($this->device(), ['platform' => 'ios']))
            ->assertOk()->assertJsonPath('data.registered', true);
        $this->assertDatabaseHas('push_devices', ['user_id' => $host->user_id, 'platform' => 'ios']);
        $this->deleteJson('/api/v1/villager/session')->assertOk();
        $this->assertDatabaseCount('push_devices', 0);
    }

    public function test_disabled_and_expired_accounts_cannot_register(): void
    {
        [$token, $user] = $this->tourist();
        $user->forceFill(['is_active' => false])->save();
        $this->withToken($token)->putJson('/api/v1/tourist/push-device', $this->device())->assertForbidden();
        $user->forceFill(['is_active' => true])->save();
        DB::table('tourist_sessions')->update(['expires_at' => now()->subMinute()]);
        $this->putJson('/api/v1/tourist/push-device', $this->device())->assertUnauthorized();
        $this->assertDatabaseCount('push_devices', 0);
    }
}
