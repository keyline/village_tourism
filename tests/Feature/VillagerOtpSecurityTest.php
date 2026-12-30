<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class VillagerOtpSecurityTest extends TestCase
{
    use RefreshDatabase;

    public function test_otp_is_hashed_one_time_and_resending_invalidates_the_previous_challenge(): void
    {
        $this->freezeTime();
        $challenge = $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertOk()->json('data');
        $this->assertNotSame($challenge['local_code'], DB::table('villager_otp_challenges')->value('code_hash'));
        $this->assertSame(64, strlen(DB::table('villager_otp_challenges')->value('code_hash')));
        $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertTooManyRequests();
        $this->travel(61)->seconds();
        $next = $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertOk()->json('data');
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertUnprocessable();
        $payload = ['challenge_id' => $next['challenge_id'], 'code' => $next['local_code']];
        $this->postJson('/api/v1/villager/otp/verify', $payload)->assertOk();
        $this->postJson('/api/v1/villager/otp/verify', $payload)->assertUnprocessable();
        $this->assertDatabaseCount('villager_sessions', 1);
    }

    public function test_incorrect_attempts_persist_and_lock_a_challenge(): void
    {
        $challenge = $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertOk()->json('data');
        for ($attempt = 1; $attempt <= 5; $attempt++) {
            $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => '000000'])->assertUnprocessable();
        }
        $this->assertSame(5, DB::table('villager_otp_challenges')->value('attempts'));
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertUnprocessable();
        $this->assertDatabaseCount('villager_sessions', 0);
    }

    public function test_expired_code_cannot_create_a_session_and_phone_hourly_limit_is_enforced(): void
    {
        $this->freezeTime();
        $challenge = $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertOk()->json('data');
        $this->travel(5)->minutes();
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertUnprocessable();
        for ($count = 0; $count < 4; $count++) {
            $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertOk();
            $this->travel(61)->seconds();
        }
        $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertTooManyRequests();
        $this->assertDatabaseCount('villager_sessions', 0);
    }

    public function test_production_never_exposes_a_local_code_or_sends_an_unconfigured_sms(): void
    {
        $this->app->instance('env', 'production');
        $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertStatus(503)->assertJsonMissingPath('data.local_code');
        $this->assertDatabaseCount('villager_otp_challenges', 0);
    }

    public function test_phone_and_challenge_inputs_reject_invalid_or_extra_values(): void
    {
        foreach (['123', '98765 43210', '+919876543210', '98765-43210', ' 9876543210', '9876543210 ', '987654321a'] as $phone) {
            $this->postJson('/api/v1/villager/otp', ['phone' => $phone])->assertUnprocessable()->assertJsonValidationErrors('phone');
        }
        $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210', 'role' => 'super_admin'])->assertUnprocessable();
        $this->postJson('/api/v1/villager/otp/verify', [])->assertUnprocessable()->assertJsonValidationErrors(['challenge_id', 'code']);
        $this->assertDatabaseCount('villager_sessions', 0);
    }
}
