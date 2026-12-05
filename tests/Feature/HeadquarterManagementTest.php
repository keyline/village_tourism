<?php

namespace Tests\Feature;

use App\Models\Headquarter;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\HeadquarterSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class HeadquarterManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    public function test_hq_master_requires_super_admin(): void
    {
        $headquarter = Headquarter::create(['name' => 'Koraput']);

        $this->get(route('admin.headquarters.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.headquarters.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.headquarters.store'), ['name' => 'Jeypore'])->assertRedirect(route('admin.login'));
        $this->put(route('admin.headquarters.update', $headquarter), ['name' => 'Changed'])->assertRedirect(route('admin.login'));
        $this->post(route('admin.headquarters.disable', $headquarter))->assertRedirect(route('admin.login'));
        $this->assertSame('active', $headquarter->fresh()->status);
    }

    public function test_admin_can_add_edit_search_disable_and_enable_hq(): void
    {
        $this->signIn();
        $this->post(route('admin.headquarters.store'), ['name' => 'Koraput'])->assertRedirect(route('admin.headquarters.index'));
        $headquarter = Headquarter::firstOrFail();

        $this->get(route('admin.headquarters.index', ['search' => 'Kora']))->assertOk()->assertSee('Koraput')->assertSee('aria-label="Deactivate Koraput"', false);
        $this->get(route('admin.headquarters.index', ['search' => 'Missing']))->assertOk()->assertDontSee('Koraput');
        $this->put(route('admin.headquarters.update', $headquarter), ['name' => 'Jeypore'])->assertRedirect(route('admin.headquarters.index'));
        $this->post(route('admin.headquarters.disable', $headquarter))->assertRedirect(route('admin.headquarters.index'));

        $this->assertDatabaseHas('headquarters', ['id' => $headquarter->id, 'name' => 'Jeypore', 'status' => 'disabled']);
        $this->assertNotNull($headquarter->fresh()->disabled_at);
        $this->assertNotNull($headquarter->fresh()->disabled_by);
        $this->get(route('admin.headquarters.index'))->assertOk()->assertSee('Inactive')->assertSee('aria-label="Activate Jeypore"', false);
        $this->get(route('admin.headquarters.edit', $headquarter))->assertStatus(409);
        $this->put(route('admin.headquarters.update', $headquarter), ['name' => 'Changed'])->assertStatus(409);
        $this->post(route('admin.headquarters.disable', $headquarter))->assertStatus(409);

        $this->post(route('admin.headquarters.enable', $headquarter))->assertRedirect(route('admin.headquarters.index'));
        $this->assertSame('active', $headquarter->fresh()->status);
        $this->assertNull($headquarter->fresh()->disabled_at);
    }

    public function test_hq_validation_rejects_duplicates_and_unexpected_fields(): void
    {
        $this->signIn();
        Headquarter::create(['name' => 'Koraput']);

        $this->post(route('admin.headquarters.store'), ['name' => 'Koraput'])->assertSessionHasErrors('name');
        $this->post(route('admin.headquarters.store'), ['name' => '<script>'])->assertSessionHasErrors('name');
        $this->post(route('admin.headquarters.store'), ['name' => 'Jeypore', 'status' => 'active'])->assertStatus(422);
        $this->assertDatabaseCount('headquarters', 1);
    }

    public function test_hq_seed_has_one_row_per_name_and_does_not_reenable_disabled_records(): void
    {
        $this->seed(HeadquarterSeeder::class);
        $headquarter = Headquarter::where('name', 'Koraput')->firstOrFail();
        $headquarter->forceFill(['status' => 'disabled'])->save();
        $this->seed(HeadquarterSeeder::class);

        $this->assertDatabaseCount('headquarters', 3);
        $this->assertDatabaseHas('headquarters', ['name' => 'Koraput', 'status' => 'disabled']);
        $this->assertDatabaseHas('headquarters', ['name' => 'Jeypore']);
        $this->assertDatabaseHas('headquarters', ['name' => 'Baripada']);
    }
}
