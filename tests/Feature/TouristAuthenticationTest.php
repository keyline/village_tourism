<?php

namespace Tests\Feature;

use App\Mail\TouristSignInCode;
use App\Models\TouristProfile;
use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class TouristAuthenticationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('tourist.otp_delivery', 'local');
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    /** @return array<string, mixed> */
    private function challenge(string $email = 'traveller@example.test'): array
    {
        return $this->postJson('/api/v1/tourist/otp', ['email' => $email])->assertOk()->json('data');
    }

    private function signIn(string $email = 'traveller@example.test'): string
    {
        $code = $this->challenge($email);

        return $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $code['challenge_id'], 'code' => $code['local_code']])->assertOk()->json('data.token');
    }

    public function test_verified_email_registers_an_active_tourist_once_and_profile_survives_logout_and_login(): void
    {
        $token = $this->signIn(' Traveller@Example.test ');
        $this->assertDatabaseHas('users', ['email' => 'traveller@example.test', 'role' => 'tourist', 'is_active' => true]);
        $user = User::query()->where('email', 'traveller@example.test')->firstOrFail();
        $this->assertNotNull($user->email_verified_at);
        $this->assertDatabaseHas('tourist_sessions', ['token_hash' => hash('sha256', $token), 'user_id' => $user->id]);
        $this->assertDatabaseMissing('tourist_sessions', ['token_hash' => $token]);
        $this->withToken($token)->getJson('/api/v1/tourist/me')->assertOk()->assertJsonPath('data.email', 'traveller@example.test')->assertJsonPath('data.phone', '');
        $this->putJson('/api/v1/tourist/me', ['name' => 'Mira', 'phone' => '+91 98765 43210', 'address' => 'Kolkata', 'version' => 1])->assertOk()->assertJsonPath('data.version', 2);
        $this->deleteJson('/api/v1/tourist/session')->assertOk();
        $this->getJson('/api/v1/tourist/me')->assertUnauthorized();
        $this->travel(61)->seconds();
        $token = $this->signIn();
        $this->withToken($token)->getJson('/api/v1/tourist/me')->assertOk()->assertJsonPath('data.name', 'Mira')->assertJsonPath('data.phone', '+91 98765 43210')->assertJsonPath('data.address', 'Kolkata');
        $this->assertDatabaseCount('tourist_profiles', 1);
        $this->assertDatabaseCount('users', 1);
        $this->assertDatabaseCount('tourist_reviews', 0);
    }

    public function test_codes_are_hashed_single_use_and_limited_by_cooldown_attempts_and_expiry(): void
    {
        $this->freezeTime();
        $first = $this->challenge();
        $this->assertNotSame($first['local_code'], DB::table('tourist_otp_challenges')->value('code_hash'));
        $this->postJson('/api/v1/tourist/otp', ['email' => 'traveller@example.test'])->assertTooManyRequests();
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $first['challenge_id'], 'code' => '000000'])->assertUnprocessable();
        }
        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $first['challenge_id'], 'code' => $first['local_code']])->assertUnprocessable();
        $this->travel(61)->seconds();
        $second = $this->challenge();
        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $first['challenge_id'], 'code' => $first['local_code']])->assertUnprocessable();
        $this->travel(5)->minutes();
        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $second['challenge_id'], 'code' => $second['local_code']])->assertUnprocessable();
        $third = $this->challenge();
        $payload = ['challenge_id' => $third['challenge_id'], 'code' => $third['local_code']];
        $this->postJson('/api/v1/tourist/otp/verify', $payload)->assertOk();
        $this->postJson('/api/v1/tourist/otp/verify', $payload)->assertUnprocessable();
        $this->assertDatabaseCount('tourist_sessions', 1);
    }

    public function test_profile_endpoints_reject_unauthorized_tampered_invalid_and_stale_updates(): void
    {
        $this->getJson('/api/v1/tourist/me')->assertUnauthorized();
        $this->putJson('/api/v1/tourist/me', [])->assertUnauthorized();
        $this->deleteJson('/api/v1/tourist/session')->assertUnauthorized();
        $token = $this->signIn();
        $this->withToken($token)->putJson('/api/v1/tourist/me', ['name' => 'Mira', 'version' => 1, 'email' => 'other@example.test'])->assertUnprocessable();
        $this->putJson('/api/v1/tourist/me', ['name' => str_repeat('a', 81), 'phone' => '123', 'address' => str_repeat('a', 1001), 'version' => 1])->assertJsonValidationErrors(['name', 'phone', 'address']);
        $this->putJson('/api/v1/tourist/me', ['name' => 'Mira', 'phone' => '', 'address' => '', 'version' => 1])->assertOk();
        $this->putJson('/api/v1/tourist/me', ['name' => 'Stale', 'version' => 1])->assertConflict();
        $this->assertDatabaseHas('users', ['email' => 'traveller@example.test', 'name' => 'Mira']);
        $this->assertDatabaseHas('tourist_profiles', ['version' => 2, 'phone' => '', 'address' => '']);
    }

    public function test_new_login_revokes_old_session_and_expired_sessions_are_rejected(): void
    {
        $this->freezeTime();
        $first = $this->signIn();
        $this->travel(61)->seconds();
        $second = $this->signIn();
        $this->withToken($first)->getJson('/api/v1/tourist/me')->assertUnauthorized();
        $this->withToken($second)->getJson('/api/v1/tourist/me')->assertOk();
        $this->travel(720)->hours();
        $this->getJson('/api/v1/tourist/me')->assertUnauthorized();
    }

    public function test_admin_can_see_app_registration_and_deactivation_blocks_existing_session_and_login(): void
    {
        $token = $this->signIn();
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $profile = TouristProfile::query()->firstOrFail();
        $this->get(route('admin.tourists.index'))->assertOk()->assertSee('traveller@example.test');
        $this->post(route('admin.tourists.deactivate', $profile), ['version' => 1])->assertRedirect();
        $this->withToken($token)->getJson('/api/v1/tourist/me')->assertUnauthorized();
        $this->assertDatabaseCount('tourist_sessions', 0);
        $this->travel(61)->seconds();
        $challenge = $this->challenge();
        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertForbidden();
        $this->assertDatabaseCount('tourist_profiles', 1);
    }

    public function test_villager_email_explains_the_role_conflict_only_after_a_valid_code(): void
    {
        $villager = User::factory()->create(['email' => 'host@example.test', 'role' => 'villager', 'is_active' => true]);
        $challenge = $this->challenge($villager->email);

        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => '000000'])
            ->assertUnprocessable()
            ->assertJsonPath('errors.code.0', 'The code is incorrect or expired. Request another code if needed.');
        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])
            ->assertForbidden()
            ->assertJsonPath('message', 'This email is registered as a Villager. Use a different email for Tourist sign-in.')
            ->assertJsonMissingPath('data.token');

        $this->assertSame('villager', $villager->fresh()->role);
        $this->assertDatabaseCount('tourist_profiles', 0);
        $this->assertDatabaseCount('tourist_sessions', 0);
    }

    public function test_admin_email_change_invalidates_app_session_and_other_roles_cannot_be_claimed(): void
    {
        $token = $this->signIn();
        $profile = TouristProfile::query()->firstOrFail();
        $reviewer = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($reviewer));
        $this->put(route('admin.tourists.update', $profile), ['name' => 'Mira', 'email' => 'changed@example.test', 'phone' => '', 'address' => '', 'version' => 1])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseCount('tourist_sessions', 0);
        $this->assertNull($profile->user->fresh()->email_verified_at);
        $this->withToken($token)->getJson('/api/v1/tourist/me')->assertUnauthorized();
        $admin = User::factory()->create(['email' => 'admin@example.test', 'role' => 'super_admin']);
        $challenge = $this->challenge('admin@example.test');
        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertForbidden()
            ->assertJsonPath('message', 'This email is registered for another account type. Use a different email for Tourist sign-in.');
        $this->assertSame('super_admin', $admin->fresh()->role);
        $this->assertDatabaseCount('tourist_profiles', 1);
    }

    public function test_mail_delivery_sends_code_without_returning_it_and_local_preview_is_blocked_in_production(): void
    {
        Mail::fake();
        config()->set('tourist.otp_delivery', 'mail');
        config()->set('mail.default', 'smtp');
        $challenge = $this->postJson('/api/v1/tourist/otp', ['email' => 'traveller@example.test'])->assertOk()->assertJsonMissingPath('data.local_code')->json('data');
        Mail::assertSent(TouristSignInCode::class, fn (TouristSignInCode $mail): bool => $mail->hasTo('traveller@example.test') && preg_match('/^[1-9][0-9]{5}$/', $mail->code) === 1);
        $sentCode = Mail::sent(TouristSignInCode::class)->first()->code;
        $this->postJson('/api/v1/tourist/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $sentCode])->assertOk()->assertJsonPath('data.profile.email', 'traveller@example.test');
        $mail = new TouristSignInCode('654321');
        $mail->assertSeeInHtml('654321');
        $mail->assertSeeInHtml('Your sign-in code');
        $mail->assertSeeInHtml('5 minutes');
        $mail->assertSeeInHtml('Do not share this code with anyone.');
        $mail->assertSeeInText('654321');
        $mail->assertSeeInText('Expires in 5 minutes. Use only once.');
        $mail->assertSeeInText('Do not share this code with anyone.');
        config()->set('tourist.otp_delivery', 'local');
        $this->app->instance('env', 'production');
        $this->postJson('/api/v1/tourist/otp', ['email' => 'other@example.test'])->assertServiceUnavailable();
        $this->assertDatabaseCount('tourist_otp_challenges', 1);
    }

    public function test_failed_email_delivery_does_not_leave_a_usable_challenge(): void
    {
        config()->set('tourist.otp_delivery', 'mail');
        config()->set('mail.default', 'smtp');
        Mail::shouldReceive('to')->with('traveller@example.test')->andReturnSelf();
        Mail::shouldReceive('send')->once()->andThrow(new \RuntimeException('Mail transport unavailable.'));
        $this->postJson('/api/v1/tourist/otp', ['email' => 'traveller@example.test'])->assertServiceUnavailable();
        $this->assertDatabaseCount('tourist_otp_challenges', 0);
        $this->assertDatabaseCount('tourist_sessions', 0);
    }

    public function test_email_hourly_limit_and_unexpected_fields_are_rejected(): void
    {
        $this->freezeTime();
        $this->postJson('/api/v1/tourist/otp', ['email' => 'bad'])->assertJsonValidationErrors('email');
        $this->postJson('/api/v1/tourist/otp', ['email' => 'traveller@example.test', 'role' => 'tourist'])->assertUnprocessable();
        for ($attempt = 0; $attempt < 5; $attempt++) {
            $this->challenge();
            $this->travel(61)->seconds();
        }
        $this->postJson('/api/v1/tourist/otp', ['email' => 'traveller@example.test'])->assertTooManyRequests();
        $this->assertDatabaseCount('tourist_profiles', 0);
    }
}
