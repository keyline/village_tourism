<?php

namespace Tests\Feature;

use App\Mail\AdminVerificationCode;
use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Symfony\Component\Mailer\Exception\TransportException;
use Tests\TestCase;

class SuperAdminLoginTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        config()->set('admin.otp_delivery', 'local');
    }

    private function admin(): User
    {
        return User::factory()->create([
            'role' => 'super_admin',
            'is_active' => true,
            'email' => 'admin@example.test',
            'password' => 'SafePassword123!',
        ]);
    }

    public function test_mail_delivery_does_not_expose_the_code_in_the_browser_session(): void
    {
        $admin = $this->admin();
        config()->set('admin.otp_delivery', 'mail');
        config()->set('admin.otp_database_preview', true);
        config()->set('mail.default', 'smtp');
        Mail::fake();

        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertRedirect(route('admin.otp'))->assertSessionMissing('admin_local_otp');

        Mail::assertSent(AdminVerificationCode::class, fn (AdminVerificationCode $mail): bool => $mail->hasTo($admin->email));
        $code = DB::table('users')->where('id', $admin->id)->value('admin_otp_code');
        $this->assertMatchesRegularExpression('/^[0-9]{6}$/', $code);
        $this->get(route('admin.otp'))->assertOk()->assertDontSee('Local development code:')->assertDontSee($code);
        $this->post(route('admin.otp.store'), ['code' => $code])->assertRedirect(route('admin.dashboard'));
        $this->assertNull(DB::table('users')->where('id', $admin->id)->value('admin_otp_code'));
    }

    public function test_verification_email_has_clear_instructions_in_html_and_text(): void
    {
        $mail = new AdminVerificationCode('654321', 'Admin');

        $mail->assertHasSubject('Your SETU Super Admin verification code');
        $mail->assertSeeInHtml('654321');
        $mail->assertSeeInHtml('expires in 2 minutes');
        $mail->assertSeeInText('654321');
        $mail->assertSeeInText('Do not share the code');
    }

    public function test_mail_failure_does_not_leave_an_active_challenge(): void
    {
        $admin = $this->admin();
        config()->set('admin.otp_delivery', 'mail');
        config()->set('admin.otp_database_preview', false);
        config()->set('mail.default', 'smtp');
        Mail::shouldReceive('to')->once()->andThrow(new TransportException('SMTP unavailable'));

        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertRedirect()->assertSessionHasErrors('email')->assertSessionMissing('admin_challenge_id');

        $this->assertDatabaseCount('admin_otp_challenges', 0);
    }

    public function test_local_database_preview_allows_verification_when_smtp_is_unavailable(): void
    {
        $admin = $this->admin();
        config()->set('admin.otp_delivery', 'mail');
        config()->set('admin.otp_database_preview', true);
        config()->set('mail.default', 'smtp');
        Mail::shouldReceive('to')->once()->andThrow(new TransportException('SMTP unavailable'));

        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertRedirect(route('admin.otp'))->assertSessionHas('admin_challenge_id');

        $code = DB::table('users')->where('id', $admin->id)->value('admin_otp_code');
        $this->assertMatchesRegularExpression('/^[0-9]{6}$/', $code);
        $this->post(route('admin.otp.store'), ['code' => $code])->assertRedirect(route('admin.dashboard'));
        $this->assertNull(DB::table('users')->where('id', $admin->id)->value('admin_otp_code'));
    }

    public function test_local_database_preview_does_not_log_the_code_when_mailer_is_log(): void
    {
        $admin = $this->admin();
        config()->set('admin.otp_delivery', 'mail');
        config()->set('admin.otp_database_preview', true);
        config()->set('mail.default', 'log');

        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertRedirect(route('admin.otp'))->assertSessionMissing('admin_local_otp');

        $this->assertMatchesRegularExpression('/^[0-9]{6}$/', DB::table('users')->where('id', $admin->id)->value('admin_otp_code'));
    }

    public function test_password_requires_otp_and_only_verified_admin_can_open_dashboard(): void
    {
        $admin = $this->admin();
        $this->get(route('admin.dashboard'))->assertRedirect(route('admin.login'));

        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertRedirect(route('admin.otp'))->assertSessionHas('admin_challenge_id')->assertCookieMissing('admin_token');

        $this->get(route('admin.dashboard'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.otp'))->assertSee('123456');

        $response = $this->post(route('admin.otp.store'), ['code' => '123456']);
        $response->assertRedirect(route('admin.dashboard'))->assertCookie('admin_token')->assertCookie('admin_refresh');
        $browserCookie = collect($response->headers->getCookies())
            ->first(fn ($cookie) => $cookie->getName() === 'admin_token');
        $this->assertNotNull($browserCookie);
        $this->assertTrue($browserCookie->isHttpOnly());
        $this->assertSame('strict', $browserCookie->getSameSite());
        $this->withUnencryptedCookie('admin_token', $browserCookie->getValue())
            ->get(route('admin.dashboard'))->assertOk()->assertSee('Welcome');
        $this->post(route('admin.logout'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.dashboard'))->assertRedirect(route('admin.login'));
        $this->assertDatabaseCount('admin_revoked_tokens', 1);
        $this->withUnencryptedCookie('admin_token', $browserCookie->getValue())
            ->get(route('admin.dashboard'))->assertRedirect(route('admin.login'));
    }

    public function test_fourth_wrong_password_locks_admin_for_fifteen_minutes(): void
    {
        $admin = $this->admin();

        for ($attempt = 0; $attempt < 4; $attempt++) {
            $this->post(route('admin.login.store'), [
                'email' => $admin->email,
                'password' => 'wrong-password',
            ])->assertSessionHasErrors('email');
        }

        $lockedUntil = $admin->fresh()->locked_until;
        $this->assertNotNull($lockedUntil);
        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertSessionHasErrors('email');
        $this->assertTrue($lockedUntil->equalTo($admin->fresh()->locked_until));

        $this->travel(16)->minutes();
        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertRedirect(route('admin.otp'));
    }

    public function test_three_wrong_otp_attempts_block_the_challenge(): void
    {
        $admin = $this->admin();
        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ]);

        for ($attempt = 0; $attempt < 3; $attempt++) {
            $this->post(route('admin.otp.store'), ['code' => '000000'])->assertSessionHasErrors('code');
        }

        $this->post(route('admin.otp.store'), ['code' => '123456'])->assertSessionHasErrors('code')->assertCookieMissing('admin_token');
        $this->assertSame(3, (int) DB::table('admin_otp_challenges')->value('failed_attempts'));
    }

    public function test_non_admin_cannot_start_login(): void
    {
        $user = User::factory()->create(['password' => 'SafePassword123!']);

        $this->post(route('admin.login.store'), [
            'email' => $user->email,
            'password' => 'SafePassword123!',
        ])->assertSessionHasErrors('email')->assertCookieMissing('admin_token');

        $this->assertDatabaseCount('admin_otp_challenges', 0);
    }

    public function test_expired_otp_cannot_issue_a_token(): void
    {
        $admin = $this->admin();
        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ]);

        $this->travel(2)->minutes();
        $this->post(route('admin.otp.store'), ['code' => '123456'])
            ->assertSessionHasErrors('code')
            ->assertCookieMissing('admin_token');
    }

    public function test_resend_is_available_after_two_minutes_and_invalidates_the_old_code(): void
    {
        $this->freezeTime();
        $admin = $this->admin();
        $this->post(route('admin.login.store'), [
            'email' => $admin->email,
            'password' => 'SafePassword123!',
        ])->assertRedirect(route('admin.otp'));

        $oldChallengeId = session('admin_challenge_id');
        $this->get(route('admin.otp'))->assertSee('data-seconds="120"', false)->assertSee('disabled', false);

        $this->travel(119)->seconds();
        $this->post(route('admin.otp.resend'))->assertSessionHasErrors('code');
        $this->assertSame($oldChallengeId, session('admin_challenge_id'));

        $this->travel(1)->seconds();
        $this->post(route('admin.otp.store'), ['code' => '123456'])->assertSessionHasErrors('code');
        $this->get(route('admin.otp'))->assertSee('data-seconds="0"', false)->assertDontSee('Local development code:');

        $this->post(route('admin.otp.resend'))->assertRedirect(route('admin.otp'));
        $newChallengeId = session('admin_challenge_id');
        $newCode = session('admin_local_otp');
        $this->assertNotSame($oldChallengeId, $newChallengeId);
        $this->assertNotSame('123456', $newCode);
        $this->assertNotNull(DB::table('admin_otp_challenges')->where('id', $oldChallengeId)->value('consumed_at'));
        $this->get(route('admin.otp'))->assertSee($newCode);

        $this->post(route('admin.otp.store'), ['code' => '123456'])->assertSessionHasErrors('code');
        $this->post(route('admin.otp.resend'))->assertSessionHasErrors('code');
        $this->post(route('admin.otp.store'), ['code' => $newCode])->assertRedirect(route('admin.dashboard'))->assertCookie('admin_token');
    }

    public function test_tampered_or_deactivated_admin_token_is_rejected(): void
    {
        $admin = $this->admin();
        $token = app(AdminToken::class)->issue($admin);

        $this->withCookie('admin_token', $token.'x')
            ->get(route('admin.dashboard'))
            ->assertRedirect(route('admin.login'));

        $admin->is_active = false;
        $admin->save();

        $this->withCookie('admin_token', $token)
            ->get(route('admin.dashboard'))
            ->assertRedirect(route('admin.login'));
    }

    public function test_token_is_rejected_when_admin_role_is_removed(): void
    {
        $admin = $this->admin();
        $token = app(AdminToken::class)->issue($admin);
        $admin->role = 'user';
        $admin->save();

        $this->withCookie('admin_token', $token)
            ->get(route('admin.dashboard'))
            ->assertRedirect(route('admin.login'));
    }

    public function test_dashboard_renders_management_sections_and_escapes_admin_name(): void
    {
        $admin = User::factory()->create([
            'role' => 'super_admin',
            'is_active' => true,
            'name' => '<script>alert(1)</script>',
        ]);
        $token = app(AdminToken::class)->issue($admin);

        $this->withCookie('admin_token', $token)
            ->get(route('home'))
            ->assertOk()
            ->assertSee('Pending enterprise approvals')
            ->assertSee('Pending listing approvals')
            ->assertDontSee('Announcements')
            ->assertDontSee('Reports')
            ->assertSee('&lt;script&gt;', false)
            ->assertDontSee('<script>alert(1)</script>', false);
    }

    public function test_expired_token_and_changed_password_are_rejected(): void
    {
        $admin = $this->admin();
        $token = app(AdminToken::class)->issue($admin);

        $this->travel(16)->minutes();
        $this->withCookie('admin_token', $token)
            ->get(route('admin.dashboard'))
            ->assertRedirect(route('admin.login'));

        $this->travelBack();
        $admin->password = 'NewSafePassword123!';
        $admin->save();
        $this->withCookie('admin_token', $token)
            ->get(route('admin.dashboard'))
            ->assertRedirect(route('admin.login'));
    }

    public function test_wrong_issuer_or_audience_is_rejected(): void
    {
        $admin = $this->admin();
        $token = app(AdminToken::class)->issue($admin);
        $issuer = config('admin.jwt_issuer');

        config()->set('admin.jwt_issuer', 'https://another-issuer.example');
        $this->withCookie('admin_token', $token)
            ->get(route('admin.dashboard'))
            ->assertRedirect(route('admin.login'));

        config()->set('admin.jwt_issuer', $issuer);
        config()->set('admin.jwt_audience', 'another-audience');
        $this->withCookie('admin_token', $token)
            ->get(route('admin.dashboard'))
            ->assertRedirect(route('admin.login'));
    }
}
