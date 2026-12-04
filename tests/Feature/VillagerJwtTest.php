<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class VillagerJwtTest extends TestCase
{
    use RefreshDatabase;

    public function test_verified_otp_issues_a_signed_jwt_and_keeps_the_profile_available_after_restart(): void
    {
        $this->freezeTime();
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210', 'approval_status' => 'approved']);
        $challenge = $this->postJson('/api/v1/villager/otp', ['phone' => $profile->phone])->assertOk()->json('data');
        $token = $this->postJson('/api/v1/villager/otp/verify', [
            'challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code'],
        ])->assertOk()->json('data.token');
        $parts = explode('.', $token);
        $this->assertCount(3, $parts);
        $claims = json_decode(base64_decode(strtr($parts[1], '-_', '+/')), true);
        $this->assertSame('setu-villager', $claims['aud']);
        $this->assertSame(2592000, $claims['exp'] - $claims['iat']);
        $this->assertArrayNotHasKey('phone', $claims);
        $this->assertNotSame($profile->phone, $claims['sub']);
        $this->assertDatabaseHas('villager_sessions', ['token_hash' => hash('sha256', $token), 'phone' => $profile->phone]);
        $this->travel(2)->days();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()
            ->assertJsonPath('data.application.status', 'approved');
        $this->travel(28)->days();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertUnauthorized();
    }

    public function test_new_login_revokes_the_previous_jwt_for_the_same_phone(): void
    {
        $sessions = app(VillagerSession::class);
        $first = $sessions->issue('9876543210');
        $second = $sessions->issue('9876543210');
        $this->withToken($first)->getJson('/api/v1/villager/me')->assertUnauthorized();
        $this->withToken($second)->getJson('/api/v1/villager/me')->assertOk();
        $this->assertDatabaseCount('villager_sessions', 1);
    }

    #[DataProvider('invalidClaims')]
    public function test_invalid_jwt_claims_are_rejected_even_with_an_existing_session(string $field, mixed $value): void
    {
        $this->freezeTime();
        $token = app(VillagerSession::class)->issue('9876543210');
        [$header, $payload] = explode('.', $token);
        $claims = json_decode(base64_decode(strtr($payload, '-_', '+/')), true);
        $claims[$field] = $value;
        $changed = $this->signed($header, $claims);
        DB::table('villager_sessions')->update(['token_hash' => hash('sha256', $changed)]);
        $this->withToken($changed)->getJson('/api/v1/villager/me')->assertUnauthorized();
    }

    /** @return array<string, array{string, mixed}> */
    public static function invalidClaims(): array
    {
        return [
            'wrong issuer' => ['iss', 'https://another.example'],
            'admin audience' => ['aud', 'village-tourism-super-admin'],
            'missing expiry' => ['exp', null],
            'expired' => ['exp', 1],
            'unbounded expiry' => ['exp', PHP_INT_MAX],
            'future issue time' => ['iat', PHP_INT_MAX],
            'not yet valid' => ['nbf', PHP_INT_MAX],
            'invalid subject' => ['sub', '9876543210'],
            'another subject' => ['sub', str_repeat('a', 64)],
            'invalid token id' => ['jti', 'not-a-uuid'],
        ];
    }

    public function test_tampered_unsigned_and_legacy_tokens_cannot_authenticate(): void
    {
        $token = app(VillagerSession::class)->issue('9876543210');
        [$header, $payload, $signature] = explode('.', $token);
        $claims = json_decode(base64_decode(strtr($payload, '-_', '+/')), true);
        $none = rtrim(strtr(base64_encode('{"alg":"none","typ":"JWT"}'), '+/', '-_'), '=');
        $tampered = $signature[0] === 'a' ? 'b'.substr($signature, 1) : 'a'.substr($signature, 1);
        foreach ([$header.'.'.$payload.'.'.$tampered, $this->signed($none, $claims), bin2hex(random_bytes(32)), 'not-a-token'] as $invalid) {
            DB::table('villager_sessions')->update(['token_hash' => hash('sha256', $invalid)]);
            $this->withToken($invalid)->getJson('/api/v1/villager/me')->assertUnauthorized();
        }
    }

    public function test_admin_token_cannot_be_used_for_a_villager_session(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin']);
        $adminToken = app(AdminToken::class)->issue($admin);
        app(VillagerSession::class)->issue('9876543210');
        DB::table('villager_sessions')->update(['token_hash' => hash('sha256', $adminToken)]);
        $this->withToken($adminToken)->getJson('/api/v1/villager/me')->assertUnauthorized();
    }

    /** @param array<string, mixed> $claims */
    private function signed(string $header, array $claims): string
    {
        $payload = rtrim(strtr(base64_encode(json_encode($claims, JSON_THROW_ON_ERROR)), '+/', '-_'), '=');
        $key = hash_hmac('sha256', 'setu-villager-jwt', config('app.key'), true);
        $signature = rtrim(strtr(base64_encode(hash_hmac('sha256', $header.'.'.$payload, $key, true)), '+/', '-_'), '=');

        return $header.'.'.$payload.'.'.$signature;
    }
}
