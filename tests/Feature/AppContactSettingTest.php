<?php

namespace Tests\Feature;

use App\Models\AppContactSetting;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\AppContactSettingSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AppContactSettingTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    public function test_only_active_admin_can_read_and_change_public_contacts(): void
    {
        $path = route('admin.app-contact-settings.edit');
        $save = route('admin.app-contact-settings.update');
        $data = ['name' => 'SETU help', 'email' => 'help@example.test', 'phone' => '9876543210'];
        $this->get($path)->assertRedirect(route('admin.login'));
        $this->put($save, $data)->assertRedirect(route('admin.login'));
        foreach (['tourist', 'villager'] as $role) {
            $this->withCookie('admin_token', app(AdminToken::class)->issue(User::factory()->create(['role' => $role])));
            $this->get($path)->assertRedirect(route('admin.login'));
            $this->put($save, $data)->assertRedirect(route('admin.login'));
        }
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->get($path)->assertOk()->assertSee('Contact details')->assertSee('Public support phone');
        $this->assertDatabaseCount('app_contact_settings', 0);
        $this->put($save, $data)->assertRedirect($path)->assertSessionHasNoErrors();
        $this->assertDatabaseHas('app_contact_settings', [...$data, 'id' => 1, 'updated_by' => $admin->id]);
        $this->assertSame($admin->email, $admin->fresh()->email);
        $this->seed(AppContactSettingSeeder::class);
        $this->assertDatabaseHas('app_contact_settings', $data);
        $admin->forceFill(['is_active' => false])->save();
        $this->put($save, ['name' => 'Blocked'])->assertRedirect(route('admin.login'));
        $this->assertDatabaseHas('app_contact_settings', $data);
    }

    public function test_contact_validation_and_clearing_optional_fields(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $path = route('admin.app-contact-settings.update');
        foreach (['123', '+919876543210', '98765 43210', '98765-43210', ' 9876543210', '9876543210 ', '9876543210/9876543211', 'abc9876543210'] as $phone) {
            $this->put($path, ['name' => 'SETU', 'phone' => $phone])->assertSessionHasErrors('phone');
        }
        $this->put($path, ['name' => '', 'email' => 'invalid'])->assertSessionHasErrors(['name', 'email']);
        $this->put($path, ['name' => 'SETU', 'updated_by' => 99])->assertUnprocessable();
        $this->assertDatabaseCount('app_contact_settings', 0);
        AppContactSetting::factory()->create(['id' => 1]);
        $this->put($path, ['name' => 'SETU team', 'email' => '', 'phone' => ''])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseHas('app_contact_settings', ['id' => 1, 'email' => null, 'phone' => null]);
        $this->assertDatabaseCount('app_contact_settings', 1);
    }
}
