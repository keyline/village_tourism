<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class VillageManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): User
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    public function test_village_routes_require_super_admin(): void
    {
        $village = Village::factory()->create();

        $this->get(route('admin.villages.index'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.villages.store'), ['name' => 'A'])->assertRedirect(route('admin.login'));
        $this->put(route('admin.villages.update', $village), ['name' => 'A'])->assertRedirect(route('admin.login'));
        $this->post(route('admin.villages.retire', $village))->assertRedirect(route('admin.login'));
        $this->post(route('admin.villages.enable', $village))->assertRedirect(route('admin.login'));
        $this->assertSame('active', $village->fresh()->status);
    }

    public function test_admin_can_add_search_edit_and_retire_a_village(): void
    {
        $admin = $this->signIn();
        $this->get(route('admin.dashboard'))->assertOk()->assertSee('aria-label="Admin sections"', false)->assertSee('aria-label="Mobile admin sections"', false)->assertSee('aria-current="page"', false);
        $this->get(route('admin.villages.create'))->assertOk()->assertSee('Choose a state or union territory')->assertSee('Angul');
        $this->post(route('admin.villages.store'), ['name' => 'Lake Village', 'district' => 'Angul', 'state' => 'Odisha'])->assertRedirect(route('admin.villages.index'));
        $village = Village::firstOrFail();

        $this->get(route('admin.villages.index', ['search' => 'Lake']))->assertOk()->assertSee('Lake Village')->assertSee('aria-label="Admin sections"', false)->assertSee('aria-label="Mobile admin sections"', false)->assertSee('Super Admin account');
        $this->get(route('admin.villages.index', ['search' => 'Missing']))->assertOk()->assertDontSee('Lake Village');
        $this->get(route('admin.villages.edit', $village))->assertOk()->assertSee('Lake Village');
        $this->put(route('admin.villages.update', $village), ['name' => 'River Village', 'district' => 'Angul', 'state' => 'Odisha'])->assertRedirect(route('admin.villages.index'));
        $this->post(route('admin.villages.retire', $village))->assertRedirect(route('admin.villages.index'));

        $this->assertDatabaseHas('villages', ['id' => $village->id, 'name' => 'River Village', 'status' => 'retired', 'retired_by' => $admin->id]);
        $this->assertNotNull($village->fresh()->retired_at);
        $this->post(route('admin.villages.retire', $village))->assertStatus(409);
        $this->put(route('admin.villages.update', $village), ['name' => 'Changed', 'district' => 'Angul', 'state' => 'Odisha'])->assertStatus(409);
    }

    public function test_admin_can_enable_an_inactive_village_without_losing_its_details_or_disable_history(): void
    {
        Log::spy();
        $admin = $this->signIn();
        $village = Village::factory()->create([
            'name' => 'Lake Village', 'district' => 'Angul', 'state' => 'Odisha',
            'status' => 'retired', 'retired_at' => '2026-12-01 09:00:00', 'retired_by' => $admin->id,
        ]);
        $this->get(route('admin.villages.index'))->assertOk()->assertSee('Inactive')->assertSee('Enable village?')->assertDontSee('Retire village?');
        $this->get(route('admin.villages.edit', $village))->assertStatus(409);

        $this->post(route('admin.villages.enable', $village))
            ->assertRedirect(route('admin.villages.index'))->assertSessionHas('status', 'Village enabled.');

        $this->assertDatabaseHas('villages', [
            'id' => $village->id, 'status' => 'active', 'name' => 'Lake Village',
            'district' => 'Angul', 'state' => 'Odisha',
            'retired_at' => '2026-12-01 09:00:00', 'retired_by' => $admin->id,
        ]);
        Log::shouldHaveReceived('info')->once()->with('Village enabled.', ['village_id' => $village->id, 'admin_id' => $admin->id]);
        $this->get(route('admin.villages.index'))->assertOk()->assertSee('Disable village?')->assertSee('Edit Lake Village');
        $this->get(route('admin.villages.edit', $village))->assertOk();
        $this->post(route('admin.villages.enable', $village))->assertStatus(409);
    }

    public function test_disabling_hides_a_village_and_enabling_restores_it_to_the_public_directory(): void
    {
        $this->signIn();
        $village = Village::factory()->create(['name' => 'Lake Village']);

        $this->post(route('admin.villages.retire', $village))
            ->assertRedirect(route('admin.villages.index'))->assertSessionHas('status', 'Village disabled.');
        $this->getJson(route('api.v1.villages.index'))->assertOk()->assertJsonCount(0, 'data');

        $this->post(route('admin.villages.enable', $village))->assertRedirect(route('admin.villages.index'));
        $this->getJson(route('api.v1.villages.index'))
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $village->id)->assertJsonPath('data.0.name', 'Lake Village');

        $this->post(route('admin.villages.retire', $village))->assertRedirect(route('admin.villages.index'));
        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'retired', 'name' => 'Lake Village']);
    }

    public function test_non_admin_cannot_enable_a_village(): void
    {
        $user = User::factory()->create(['role' => 'user', 'is_active' => true]);
        $village = Village::factory()->create(['status' => 'retired']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($user));

        $this->post(route('admin.villages.enable', $village))->assertRedirect(route('admin.login'));

        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'retired']);
    }

    public function test_status_actions_reject_unexpected_fields_without_changing_the_record(): void
    {
        $this->signIn();
        $village = Village::factory()->create(['status' => 'retired', 'name' => 'Lake Village']);

        $this->post(route('admin.villages.enable', $village), ['name' => 'Changed'])->assertStatus(422);

        $this->assertDatabaseHas('villages', ['id' => $village->id, 'status' => 'retired', 'name' => 'Lake Village']);
        $village->forceFill(['status' => 'active'])->save();
        $this->post(route('admin.villages.retire', $village), ['status' => 'active'])->assertStatus(422);
        $this->assertSame('active', $village->fresh()->status);
    }

    public function test_village_validation_and_duplicate_area_are_enforced(): void
    {
        $this->signIn();
        Village::factory()->create(['name' => 'Lake', 'district' => 'Angul', 'state' => 'Odisha']);

        $this->post(route('admin.villages.store'), [])->assertSessionHasErrors(['name', 'district', 'state']);
        $this->post(route('admin.villages.store'), ['name' => 'Lake', 'district' => 'Angul', 'state' => 'Odisha'])->assertSessionHasErrors('name');
        $this->post(route('admin.villages.store'), ['name' => 'Lake', 'district' => 'Cuttack', 'state' => 'Odisha'])->assertRedirect(route('admin.villages.index'));
        $this->put(route('admin.villages.update', Village::where('district', 'Cuttack')->firstOrFail()), ['name' => 'Lake', 'district' => 'Angul', 'state' => 'Odisha'])->assertSessionHasErrors('name');
        $this->post(route('admin.villages.store'), ['name' => 'Other', 'district' => 'Angul', 'state' => 'Odisha', 'status' => 'retired'])->assertStatus(422);
        $this->post(route('admin.villages.store'), ['name' => 'Other', 'district' => 'Kolkata', 'state' => 'Odisha'])->assertSessionHasErrors('district');
        $this->post(route('admin.villages.store'), ['name' => 'Other', 'district' => 'Angul', 'state' => 'Invalid'])->assertSessionHasErrors(['state', 'district']);
    }

    public function test_village_names_are_escaped_in_list(): void
    {
        $this->signIn();
        Village::factory()->create(['name' => '<script>alert(1)</script>']);

        $this->get(route('admin.villages.index'))->assertOk()->assertSee('&lt;script&gt;', false)->assertDontSee('<script>alert(1)</script>', false);
    }
}
