<?php

namespace Tests\Feature;

use App\Models\AppUpdateSetting;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\AppUpdateSettingSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class AppUpdateSettingTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    /** @return array<string, mixed> */
    private function settings(): array
    {
        return [
            'android_minimum_version' => '1.10.0',
            'ios_minimum_version' => '2.0.0',
            'android_store_url' => 'https://play.google.com/store/apps/details?id=com.example.setu_app',
            'ios_store_url' => 'https://apps.apple.com/in/app/setu/id123456789',
            'revision' => 0,
        ];
    }

    private function signInAdmin(): User
    {
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    public function test_only_active_super_admin_can_read_and_save_settings(): void
    {
        $edit = route('admin.app-update-settings.edit');
        $save = route('admin.app-update-settings.update');
        $this->get($edit)->assertRedirect(route('admin.login'));
        $this->put($save, $this->settings())->assertRedirect(route('admin.login'));
        foreach (['tourist', 'villager'] as $role) {
            $this->withCookie('admin_token', app(AdminToken::class)->issue(User::factory()->create(['role' => $role])));
            $this->get($edit)->assertRedirect(route('admin.login'));
            $this->put($save, $this->settings())->assertRedirect(route('admin.login'));
        }
        $admin = $this->signInAdmin();
        $this->get($edit)->assertOk()->assertSee('Android minimum version')->assertSee('iOS minimum version')->assertSee('App Updates');
        Log::spy();
        $this->put($save, $this->settings())->assertRedirect($edit)->assertSessionHasNoErrors();
        $this->assertDatabaseHas('app_update_settings', [...$this->settings(), 'revision' => 1, 'updated_by' => $admin->id]);
        Log::shouldHaveReceived('info')->withArgs(fn (string $message, array $context): bool => $message === 'App minimum versions updated.'
            && $context['admin_id'] === $admin->id && $context['after']['android_minimum_version'] === '1.10.0')->once();
        $admin->forceFill(['is_active' => false])->save();
        $this->put($save, [...$this->settings(), 'revision' => 1])->assertRedirect(route('admin.login'));
        $this->assertDatabaseHas('app_update_settings', ['revision' => 1]);
    }

    public function test_public_api_has_platform_policies_without_private_admin_data(): void
    {
        $api = route('api.v1.app-update-settings.show');
        $this->getJson($api)->assertOk()->assertExactJson(['data' => [
            'android' => ['minimum_version' => null, 'store_url' => null],
            'ios' => ['minimum_version' => null, 'store_url' => null],
        ]]);
        $admin = $this->signInAdmin();
        $data = $this->settings();
        $this->put(route('admin.app-update-settings.update'), $data)->assertSessionHasNoErrors();
        $this->getJson($api)->assertOk()->assertHeader('Cache-Control', 'no-store, private')->assertExactJson(['data' => [
            'android' => ['minimum_version' => $data['android_minimum_version'], 'store_url' => $data['android_store_url']],
            'ios' => ['minimum_version' => $data['ios_minimum_version'], 'store_url' => $data['ios_store_url']],
        ]])->assertDontSee($admin->email);
        $this->seed(AppUpdateSettingSeeder::class);
        $this->assertDatabaseHas('app_update_settings', ['android_minimum_version' => '1.10.0', 'revision' => 1]);
    }

    public function test_clearing_one_platform_removes_only_its_requirement(): void
    {
        $this->signInAdmin();
        AppUpdateSetting::factory()->create(['id' => 1, ...$this->settings()]);
        $this->put(route('admin.app-update-settings.update'), [
            ...$this->settings(), 'android_minimum_version' => '', 'android_store_url' => '',
        ])->assertSessionHasNoErrors()->assertRedirect();
        $this->getJson(route('api.v1.app-update-settings.show'))->assertJsonPath('data.android.minimum_version', null)
            ->assertJsonPath('data.android.store_url', null)->assertJsonPath('data.ios.minimum_version', '2.0.0');
        $this->assertDatabaseCount('app_update_settings', 1);
    }

    public function test_stale_forms_and_unexpected_fields_cannot_overwrite_settings(): void
    {
        $this->signInAdmin();
        $save = route('admin.app-update-settings.update');
        $this->put($save, $this->settings())->assertSessionHasNoErrors();
        $this->put($save, [...$this->settings(), 'android_minimum_version' => '3.0.0'])->assertSessionHasErrors('revision');
        $this->put($save, [...$this->settings(), 'revision' => 1, 'updated_by' => 999])->assertUnprocessable();
        $this->assertDatabaseHas('app_update_settings', ['android_minimum_version' => '1.10.0', 'revision' => 1]);
    }

    /** @return array<string, array{string, mixed}> */
    public static function invalidSettings(): array
    {
        return [
            'missing revision' => ['revision', null],
            'negative revision' => ['revision', -1],
            'incomplete version' => ['android_minimum_version', '1.2'],
            'prefixed version' => ['android_minimum_version', 'v1.2.3'],
            'leading zeroes' => ['ios_minimum_version', '01.2.3'],
            'build suffix' => ['ios_minimum_version', '1.2.3+4'],
            'wildcard separators' => ['ios_minimum_version', '1x2x3'],
            'oversized version' => ['ios_minimum_version', '100000.2.3'],
            'missing play link' => ['android_store_url', ''],
            'missing apple link' => ['ios_store_url', null],
            'http link' => ['android_store_url', 'http://play.google.com/store/apps/details?id=com.example.setu'],
            'wrong host' => ['android_store_url', 'https://play.google.com.evil.test/store/apps/details?id=com.example.setu'],
            'wrong app store' => ['ios_store_url', 'https://play.google.com/store/apps/details?id=com.example.setu'],
            'not an app page' => ['ios_store_url', 'https://apps.apple.com/'],
            'missing app id' => ['android_store_url', 'https://play.google.com/store/apps/details'],
            'array app id' => ['android_store_url', 'https://play.google.com/store/apps/details?id[]=com.example.setu'],
            'credentials' => ['android_store_url', 'https://person@play.google.com/store/apps/details?id=com.example.setu'],
            'nonstandard port' => ['ios_store_url', 'https://apps.apple.com:444/app/id123'],
            'fragment' => ['ios_store_url', 'https://apps.apple.com/app/id123#link'],
            'script link' => ['ios_store_url', 'javascript:alert(1)'],
        ];
    }

    #[DataProvider('invalidSettings')]
    public function test_invalid_settings_do_not_get_saved(string $field, mixed $value): void
    {
        $this->signInAdmin();
        $this->put(route('admin.app-update-settings.update'), [...$this->settings(), $field => $value])->assertSessionHasErrors($field);
        $this->assertDatabaseCount('app_update_settings', 0);
    }

    public function test_partial_forms_cannot_remove_a_link_while_leaving_an_active_requirement(): void
    {
        $this->signInAdmin();
        $this->put(route('admin.app-update-settings.update'), $this->settings())->assertSessionHasNoErrors();
        $this->put(route('admin.app-update-settings.update'), ['revision' => 1, 'android_store_url' => ''])
            ->assertSessionHasErrors(['android_minimum_version', 'ios_minimum_version', 'ios_store_url']);
        $this->assertDatabaseHas('app_update_settings', ['revision' => 1, 'android_minimum_version' => '1.10.0']);
    }
}
