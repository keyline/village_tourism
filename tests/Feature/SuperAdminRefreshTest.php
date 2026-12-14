<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\AdminRefreshToken;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class SuperAdminRefreshTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $this->freezeTime();
    }

    private function admin(): User
    {
        return User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
    }

    public function test_refresh_rotates_cookie_after_access_token_expires_and_replay_revokes_chain(): void
    {
        $admin = $this->admin();
        $access = app(AdminToken::class)->issue($admin);
        $refresh = app(AdminRefreshToken::class)->issue($admin);

        $this->travel(16)->minutes();
        $this->withCookie('admin_token', $access)->withCookie('admin_refresh', $refresh)
            ->get(route('admin.dashboard'))->assertOk()->assertSee('Continuing your secure session');
        $this->get(route('home'))->assertOk()->assertSee('Continuing your secure session');

        $response = $this->post(route('admin.refresh'));
        $response->assertRedirect(route('admin.dashboard'))->assertCookie('admin_token')->assertCookie('admin_refresh');
        $newRefresh = collect($response->headers->getCookies())
            ->first(fn ($cookie) => $cookie->getName() === 'admin_refresh');
        $newAccess = collect($response->headers->getCookies())
            ->first(fn ($cookie) => $cookie->getName() === 'admin_token');
        $this->assertNotNull($newRefresh);
        $this->assertNotNull($newAccess);
        $this->assertTrue($newRefresh->isHttpOnly());
        $this->assertSame('strict', $newRefresh->getSameSite());
        $this->withUnencryptedCookie('admin_token', $newAccess->getValue())
            ->get(route('admin.dashboard'))->assertOk();

        $this->withCookie('admin_refresh', $refresh)->post(route('admin.refresh'))
            ->assertRedirect(route('admin.login'));
        $this->assertNotNull(DB::table('admin_refresh_tokens')->value('revoked_at'));
        $this->withUnencryptedCookie('admin_refresh', $newRefresh->getValue())
            ->post(route('admin.refresh'))->assertRedirect(route('admin.login'));
    }

    public function test_refresh_expires_after_seven_days(): void
    {
        $admin = $this->admin();
        $refresh = app(AdminRefreshToken::class)->issue($admin);

        $this->travel(7)->days();
        $this->withCookie('admin_refresh', $refresh)
            ->post(route('admin.refresh'))->assertRedirect(route('admin.login'));
    }

    public function test_password_change_and_deactivation_revoke_refresh_tokens(): void
    {
        $admin = $this->admin();
        $first = app(AdminRefreshToken::class)->issue($admin);
        $admin->password = 'AnotherSafePassword123!';
        $admin->save();

        $this->assertNotNull(DB::table('admin_refresh_tokens')->where('id', explode('.', $first)[0])->value('revoked_at'));
        $this->withCookie('admin_refresh', $first)
            ->post(route('admin.refresh'))->assertRedirect(route('admin.login'));

        $second = app(AdminRefreshToken::class)->issue($admin);
        $admin->is_active = false;
        $admin->save();
        $this->assertNotNull(DB::table('admin_refresh_tokens')->where('id', explode('.', $second)[0])->value('revoked_at'));
        $this->withCookie('admin_refresh', $second)
            ->post(route('admin.refresh'))->assertRedirect(route('admin.login'));
    }

    public function test_logout_revokes_refresh_token_even_after_access_token_expired(): void
    {
        $admin = $this->admin();
        $access = app(AdminToken::class)->issue($admin);
        $refresh = app(AdminRefreshToken::class)->issue($admin);

        $this->travel(16)->minutes();
        $this->withCookie('admin_token', $access)->withCookie('admin_refresh', $refresh)
            ->post(route('admin.logout'))->assertRedirect(route('admin.login'));
        $this->assertNotNull(DB::table('admin_refresh_tokens')->value('revoked_at'));
        $this->withCookie('admin_refresh', $refresh)
            ->post(route('admin.refresh'))->assertRedirect(route('admin.login'));
    }

    public function test_refresh_without_cookie_is_denied(): void
    {
        $this->post(route('admin.refresh'))->assertRedirect(route('admin.login'));

        $this->assertDatabaseCount('admin_refresh_tokens', 0);
    }

    public function test_refresh_post_requires_csrf_token(): void
    {
        app()->detectEnvironment(fn () => 'local');
        $admin = $this->admin();
        $refresh = app(AdminRefreshToken::class)->issue($admin);

        $this->withCookie('admin_refresh', $refresh)
            ->post(route('admin.refresh'))->assertStatus(419);
        $this->assertNull(DB::table('admin_refresh_tokens')->value('revoked_at'));
    }

    public function test_full_page_renewal_returns_to_the_original_listing_page_and_filters(): void
    {
        $admin = $this->admin();
        $access = app(AdminToken::class)->issue($admin);
        $refresh = app(AdminRefreshToken::class)->issue($admin);
        $page = route('admin.tours.index', ['search' => 'Craft trail', 'status' => 'approved']);
        $this->travel(16)->minutes();
        $this->withCookie('admin_token', $access)->withCookie('admin_refresh', $refresh)
            ->get($page)->assertOk()->assertSee('refresh-form');
        $this->post(route('admin.refresh'))->assertRedirect(parse_url($page, PHP_URL_PATH).'?'.parse_url($page, PHP_URL_QUERY));
        $this->assertNull(session('url.intended'));
    }

    public function test_background_renewal_rotates_expiring_tokens_and_preserves_open_form_csrf(): void
    {
        $admin = $this->admin();
        $access = app(AdminToken::class)->issue($admin);
        $refresh = app(AdminRefreshToken::class)->issue($admin);
        $oldHash = DB::table('admin_refresh_tokens')->value('token_hash');
        $this->travel(14)->minutes();
        app()->detectEnvironment(fn () => 'local');
        $response = $this->withCredentials()->withSession(['_token' => 'existing-form-token'])
            ->withHeader('X-CSRF-TOKEN', 'existing-form-token')
            ->withCookie('admin_token', $access)->withCookie('admin_refresh', $refresh)
            ->postJson(route('admin.refresh'));
        $response->assertOk()->assertExactJson(['expires_in' => 900])->assertCookie('admin_token')->assertCookie('admin_refresh')
            ->assertHeader('Cache-Control', 'no-store, private')->assertSessionHas('_token', 'existing-form-token');
        $this->assertNotSame($oldHash, DB::table('admin_refresh_tokens')->value('token_hash'));
        $this->assertNull(DB::table('admin_refresh_tokens')->value('revoked_at'));
        $newAccess = collect($response->headers->getCookies())->first(fn ($cookie) => $cookie->getName() === 'admin_token');
        $this->withUnencryptedCookie('admin_token', $newAccess->getValue())->get(route('admin.tours.index'))->assertOk();
    }

    public function test_other_tabs_reuse_a_recently_renewed_access_token_without_rotating_again(): void
    {
        $admin = $this->admin();
        $access = app(AdminToken::class)->issue($admin);
        $refresh = app(AdminRefreshToken::class)->issue($admin);
        $oldHash = DB::table('admin_refresh_tokens')->value('token_hash');
        $this->withCredentials()->withCookie('admin_token', $access)->withCookie('admin_refresh', $refresh)
            ->postJson(route('admin.refresh'))->assertOk()->assertExactJson(['expires_in' => 900])->assertCookieMissing('admin_refresh');
        $this->assertSame($oldHash, DB::table('admin_refresh_tokens')->value('token_hash'));
        foreach (['home', 'admin.tours.index'] as $route) {
            $this->get(route($route))->assertOk()->assertSee('admin-session.js')->assertSee('data-expires-in="900"', false);
        }
    }

    public function test_background_renewal_failure_returns_json_without_navigation_or_token_leaks(): void
    {
        $admin = $this->admin();
        $refresh = app(AdminRefreshToken::class)->issue($admin);
        $admin->forceFill(['is_active' => false])->save();
        $this->withCredentials()->withCookie('admin_refresh', $refresh)->postJson(route('admin.refresh'))
            ->assertUnauthorized()->assertJsonPath('message', 'Your session has expired. Please sign in again.')
            ->assertCookieExpired('admin_token')->assertCookieExpired('admin_refresh');
        $this->getJson(route('admin.tours.index'))->assertUnauthorized()->assertJsonMissingPath('token');
        $this->postJson(route('admin.refresh'), ['redirect' => 'https://example.test'])
            ->assertUnprocessable();
    }

    public function test_background_renewal_recovers_after_the_tab_has_slept_past_access_expiry(): void
    {
        $admin = $this->admin();
        $access = app(AdminToken::class)->issue($admin);
        $refresh = app(AdminRefreshToken::class)->issue($admin);
        $this->travel(16)->minutes();
        $this->withCredentials()->withCookie('admin_token', $access)->withCookie('admin_refresh', $refresh)
            ->postJson(route('admin.refresh'))->assertOk()->assertExactJson(['expires_in' => 900])
            ->assertCookie('admin_token')->assertCookie('admin_refresh');
    }
}
