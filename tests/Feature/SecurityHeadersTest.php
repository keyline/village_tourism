<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class SecurityHeadersTest extends TestCase
{
    use RefreshDatabase;

    /** @return array<string, array{string, int}> */
    public static function adminEntryPages(): array
    {
        return [
            'root login' => ['/', 200],
            'login' => ['/admin/login', 200],
            'unknown admin page' => ['/admin/not-a-page', 404],
        ];
    }

    #[DataProvider('adminEntryPages')]
    public function test_admin_entry_and_error_pages_receive_browser_protections(string $path, int $status): void
    {
        config()->set('app.debug', false);

        $this->get($path)->assertStatus($status)
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('Referrer-Policy', 'strict-origin-when-cross-origin')
            ->assertHeader('Content-Security-Policy', "frame-ancestors 'none'; object-src 'none'; base-uri 'self'")
            ->assertHeader('Content-Security-Policy-Report-Only')
            ->assertHeaderContains('Cache-Control', 'no-store')
            ->assertHeaderMissing('Strict-Transport-Security');
    }

    /** @return array<string, array{string}> */
    public static function dashboardPaths(): array
    {
        return ['root dashboard' => ['/'], 'admin dashboard' => ['/admin/dashboard']];
    }

    #[DataProvider('dashboardPaths')]
    public function test_authenticated_dashboard_is_rendered_without_browser_storage(string $path): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        $this->get($path)->assertOk()->assertSee('Welcome back, '.$admin->name)
            ->assertHeaderContains('Cache-Control', 'no-store')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('Content-Security-Policy-Report-Only');
    }

    public function test_session_renewal_page_keeps_its_script_and_browser_protections(): void
    {
        $this->withCookie('admin_refresh', 'test-refresh-cookie');

        $this->get('/admin/dashboard')->assertOk()->assertSee('Continuing your secure session')
            ->assertSee("document.getElementById('refresh-form').submit();", false)
            ->assertHeaderContains('Cache-Control', 'no-store')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeaderContains('Content-Security-Policy-Report-Only', "script-src 'self' 'unsafe-inline'");
    }

    /** @return array<string, array{int}> */
    public static function errorStatuses(): array
    {
        return ['forbidden' => [403], 'expired form' => [419], 'throttled' => [429], 'server error' => [500]];
    }

    #[DataProvider('errorStatuses')]
    public function test_admin_error_responses_keep_protections_and_their_status(int $status): void
    {
        config()->set('app.debug', false);
        Route::get('/admin/security-test-error', static function () use ($status): void {
            abort($status);
        });

        $this->get('/admin/security-test-error')->assertStatus($status)
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeaderContains('Cache-Control', 'no-store');
    }

    public function test_oversized_request_is_protected_even_before_the_router_runs(): void
    {
        config()->set('app.debug', false);
        $this->withServerVariables(['CONTENT_LENGTH' => '999999999']);

        $this->get('/admin/login')->assertStatus(413)
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeaderContains('Cache-Control', 'no-store');
    }

    public function test_admin_json_authentication_failure_is_not_stored(): void
    {
        $this->getJson('/admin/villagers')->assertUnauthorized()
            ->assertHeader('Content-Type', 'application/json')
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeaderContains('Cache-Control', 'no-store');
    }

    public function test_public_json_keeps_its_content_type_payload_and_cache_policy(): void
    {
        Route::get('/api/security-test-public', static fn () => response()->json(
            ['available' => true], 200, ['Cache-Control' => 'public, max-age=300'],
        ));

        $this->getJson('/api/security-test-public')->assertOk()->assertExactJson(['available' => true])
            ->assertHeader('Content-Type', 'application/json')
            ->assertHeaderContains('Cache-Control', 'public')
            ->assertHeaderContains('Cache-Control', 'max-age=300')
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeaderMissing('Content-Security-Policy-Report-Only');
    }

    /** @return array<string, array{string, string, bool}> */
    public static function transportEnvironments(): array
    {
        return [
            'production HTTPS' => ['production', 'https://localhost/admin/login', true],
            'production HTTP' => ['production', 'http://localhost/admin/login', false],
            'local HTTPS' => ['local', 'https://localhost/admin/login', false],
            'testing HTTPS' => ['testing', 'https://localhost/admin/login', false],
        ];
    }

    #[DataProvider('transportEnvironments')]
    public function test_hsts_is_sent_only_for_production_https(string $environment, string $url, bool $expected): void
    {
        $this->app['env'] = $environment;

        $response = $this->get($url)->assertOk();

        if ($expected) {
            $response->assertHeader('Strict-Transport-Security', 'max-age=86400');
        } else {
            $response->assertHeaderMissing('Strict-Transport-Security');
        }
    }

    public function test_untrusted_forwarded_https_header_does_not_enable_hsts_on_http(): void
    {
        $this->app['env'] = 'production';

        $this->withHeader('X-Forwarded-Proto', 'https')->get('http://localhost/admin/login')
            ->assertOk()->assertHeaderMissing('Strict-Transport-Security');
    }
}
