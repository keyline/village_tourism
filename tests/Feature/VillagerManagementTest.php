<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use App\Services\VillagerOtp;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class VillagerManagementTest extends TestCase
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

    /** @return array<string, mixed> */
    private function details(VillagerProfile $profile): array
    {
        return ['phone' => $profile->phone, 'name' => 'Updated villager', 'address' => 'Village lane beside the school', 'village_id' => $profile->village_id, 'submission_version' => $profile->submission_version ?? 1];
    }

    public function test_all_is_selected_by_default_and_account_actions_and_filters_match_access(): void
    {
        $this->signIn();
        $active = VillagerProfile::factory()->create();
        $inactive = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'villager', 'is_active' => false])->id]);
        $response = $this->get(route('admin.villagers.pending'))->assertOk()->assertViewHas('status', 'all')
            ->assertSee('value="all" selected', false)->assertSee('autocomplete="off"', false)
            ->assertSee('Disable '.$active->user->name)->assertSee('Enable '.$inactive->user->name)
            ->assertSee(route('admin.villagers.edit', $active))->assertSee(route('admin.villagers.destroy', $active));
        $this->assertStringNotContainsString('value="pending" selected', $response->getContent());
        $this->get(route('admin.villagers.pending', ['status' => 'inactive']))->assertOk()->assertSee($inactive->user->name)->assertDontSee($active->user->name);
        $this->get(route('admin.villagers.pending', ['status' => 'active']))->assertOk()->assertSee($active->user->name)->assertDontSee($inactive->user->name);
    }

    public function test_management_endpoints_require_super_admin_and_cannot_modify_other_roles(): void
    {
        $profile = VillagerProfile::factory()->create();
        $this->get(route('admin.villagers.edit', $profile))->assertRedirect(route('admin.login'));
        $this->put(route('admin.villagers.update', $profile), $this->details($profile))->assertRedirect(route('admin.login'));
        foreach (['disable', 'enable'] as $action) {
            $this->post(route('admin.villagers.'.$action, $profile), ['submission_version' => 1])->assertRedirect(route('admin.login'));
        }
        $this->delete(route('admin.villagers.destroy', $profile), ['submission_version' => 1])->assertRedirect(route('admin.login'));
        $this->signIn();
        $other = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'user'])->id]);
        $this->get(route('admin.villagers.edit', $other))->assertNotFound();
        $this->put(route('admin.villagers.update', $other), $this->details($other))->assertNotFound();
        foreach (['disable', 'enable'] as $action) {
            $this->post(route('admin.villagers.'.$action, $other), ['submission_version' => 1])->assertNotFound();
        }
        $this->delete(route('admin.villagers.destroy', $other), ['submission_version' => 1])->assertNotFound();
        $this->assertTrue($other->user->fresh()->is_active);
        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'deleted_at' => null]);
    }

    public function test_admin_edits_preserve_verified_phone_approval_and_original_review_history(): void
    {
        $admin = $this->signIn();
        $profile = VillagerProfile::factory()->create();
        $originalPhone = $profile->phone;
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertRedirect();
        $token = app(VillagerSession::class)->issue($originalPhone);
        $village = Village::factory()->create();
        $data = $this->details($profile);
        $data['village_id'] = $village->id;
        $this->get(route('admin.villagers.edit', $profile))->assertOk()->assertSee('name="phone"', false)->assertDontSee('readonly', false)->assertSee($originalPhone);
        $this->put(route('admin.villagers.update', $profile), $data)->assertRedirect(route('admin.villagers.show', $profile));
        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'phone' => $originalPhone, 'village_id' => $village->id, 'approval_status' => 'approved', 'reviewed_by' => $admin->id, 'submission_version' => 2]);
        $this->assertSame('Updated villager', $profile->user->fresh()->name);
        $this->assertDatabaseCount('villager_application_reviews', 1);
        $this->assertDatabaseHas('villager_application_reviews', ['villager_profile_id' => $profile->id, 'submission_version' => 1, 'decision' => 'approved']);
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()->assertJsonPath('data.application.name', 'Updated villager')->assertJsonPath('data.application.village.id', $village->id);
    }

    public function test_mobile_change_revokes_both_numbers_sessions_and_codes_and_requires_fresh_otp(): void
    {
        $this->freezeTime();
        $admin = $this->signIn();
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210']);
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertRedirect();
        $oldToken = app(VillagerSession::class)->issue($profile->phone);
        $newToken = app(VillagerSession::class)->issue('9123456789');
        $oldChallenge = app(VillagerOtp::class)->request($profile->phone);
        $newChallenge = app(VillagerOtp::class)->request('9123456789');
        $data = [...$this->details($profile), 'phone' => '9123456789'];

        $this->put(route('admin.villagers.update', $profile), $data)->assertRedirect(route('admin.villagers.show', $profile));

        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'user_id' => $profile->user_id, 'phone' => '9123456789', 'approval_status' => 'approved', 'reviewed_by' => $admin->id, 'submission_version' => 2]);
        $this->assertDatabaseCount('villager_profiles', 1);
        $this->assertDatabaseCount('villager_application_reviews', 1);
        $this->assertDatabaseCount('villager_sessions', 0);
        foreach ([$oldToken, $newToken] as $token) {
            $this->withToken($token)->getJson('/api/v1/villager/me')->assertUnauthorized();
        }
        foreach ([$oldChallenge, $newChallenge] as $challenge) {
            $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertUnprocessable();
        }
        $this->travel(61)->seconds();
        $challenge = app(VillagerOtp::class)->request('9123456789');
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])
            ->assertOk()->assertJsonPath('data.phone', '9123456789')->assertJsonPath('data.application.id', $profile->id)->assertJsonPath('data.application.status', 'approved');
    }

    public function test_mobile_change_rejects_invalid_duplicate_and_removed_accounts_numbers_without_revoking_access(): void
    {
        $this->signIn();
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210']);
        $other = VillagerProfile::factory()->create(['phone' => '9123456789']);
        $removed = VillagerProfile::factory()->create(['phone' => '9234567890']);
        $removed->delete();
        $token = app(VillagerSession::class)->issue($profile->phone);
        foreach (['', '12345', '5123456789', '98765 43210', '+919876543210', '98765-43210', ' 9876543210', '9876543210 ', '987654321a', $other->phone, $removed->phone] as $phone) {
            $this->put(route('admin.villagers.update', $profile), [...$this->details($profile), 'phone' => $phone])->assertSessionHasErrors('phone');
        }
        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'phone' => '9876543210', 'submission_version' => 1]);
        $this->assertDatabaseHas('villager_sessions', ['token_hash' => hash('sha256', $token), 'phone' => '9876543210']);
    }

    public function test_stale_mobile_change_cannot_revoke_current_access_or_overwrite_new_number(): void
    {
        $this->signIn();
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210']);
        $this->put(route('admin.villagers.update', $profile), [...$this->details($profile), 'phone' => '9123456789'])->assertRedirect();
        $token = app(VillagerSession::class)->issue('9123456789');

        $this->put(route('admin.villagers.update', $profile), [...$this->details($profile), 'phone' => '9234567890'])->assertConflict();

        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'phone' => '9123456789', 'submission_version' => 2]);
        $this->assertDatabaseHas('villager_sessions', ['token_hash' => hash('sha256', $token), 'phone' => '9123456789']);
    }

    public function test_edit_validation_rejects_tampering_and_inactive_reassignment(): void
    {
        $this->signIn();
        $profile = VillagerProfile::factory()->create();
        foreach (['approval_status' => 'approved', 'is_active' => false, 'user_id' => 123] as $key => $value) {
            $this->put(route('admin.villagers.update', $profile), $this->details($profile) + [$key => $value])->assertStatus(422);
        }
        $this->put(route('admin.villagers.update', $profile), ['submission_version' => 1, 'name' => '', 'address' => 'short', 'village_id' => 99999])->assertSessionHasErrors(['name', 'address', 'village_id']);
        $retired = Village::factory()->create(['status' => 'retired']);
        $data = $this->details($profile);
        $data['village_id'] = $retired->id;
        $this->put(route('admin.villagers.update', $profile), $data)->assertSessionHasErrors('village_id');
        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'approval_status' => 'pending', 'submission_version' => 1]);
        $profile->village->forceFill(['status' => 'retired'])->save();
        $this->get(route('admin.villagers.edit', $profile))->assertOk();
        $this->put(route('admin.villagers.update', $profile), $this->details($profile))->assertRedirect();
        $this->assertSame($profile->village_id, $profile->fresh()->village_id);
    }

    public function test_disabling_revokes_sessions_and_codes_and_enabling_preserves_approval(): void
    {
        $this->freezeTime();
        $this->signIn();
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210', 'approval_status' => 'approved']);
        $token = app(VillagerSession::class)->issue($profile->phone);
        $challenge = app(VillagerOtp::class)->request($profile->phone);
        $this->post(route('admin.villagers.disable', $profile), ['submission_version' => 1])->assertRedirect();
        $this->assertFalse($profile->user->fresh()->is_active);
        $this->assertDatabaseCount('villager_sessions', 0);
        $this->assertNotNull(DB::table('villager_otp_challenges')->value('consumed_at'));
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertUnauthorized();
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertUnprocessable();
        $this->travel(61)->seconds();
        $challenge = app(VillagerOtp::class)->request($profile->phone);
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertForbidden();
        $this->post(route('admin.villagers.disable', $profile), ['submission_version' => 2])->assertConflict();
        $this->post(route('admin.villagers.enable', $profile), ['submission_version' => 2])->assertRedirect();
        $this->assertTrue($profile->user->fresh()->is_active);
        $this->post(route('admin.villagers.enable', $profile), ['submission_version' => 3])->assertConflict();
        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'approval_status' => 'approved', 'submission_version' => 3]);
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertUnauthorized();
        $this->travel(61)->seconds();
        $challenge = app(VillagerOtp::class)->request($profile->phone);
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertOk()->assertJsonPath('data.application.status', 'approved');
    }

    public function test_enabling_a_pending_account_never_approves_it(): void
    {
        $this->signIn();
        $profile = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'villager', 'is_active' => false])->id]);
        $this->post(route('admin.villagers.enable', $profile), ['submission_version' => 1])->assertRedirect();
        $this->assertTrue($profile->user->fresh()->is_active);
        $this->assertSame('pending', $profile->fresh()->approval_status);
        $this->assertDatabaseCount('villager_application_reviews', 0);
    }

    public function test_remove_retains_history_excludes_counts_and_blocks_phone_re_registration(): void
    {
        $admin = $this->signIn();
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210']);
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertRedirect();
        $token = app(VillagerSession::class)->issue($profile->phone);
        $this->delete(route('admin.villagers.destroy', $profile), ['submission_version' => 1])->assertRedirect(route('admin.villagers.pending'));
        $this->assertSoftDeleted($profile);
        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'removed_by' => $admin->id]);
        $this->assertDatabaseCount('villager_application_reviews', 1);
        $this->assertFalse($profile->user->fresh()->is_active);
        $this->get(route('admin.villagers.pending'))->assertOk()->assertDontSee($profile->user->name);
        $this->get(route('admin.dashboard'))->assertOk()->assertViewHas('registeredVillagerCount', 0);
        $this->get(route('admin.villagers.edit', $profile))->assertNotFound();
        $this->post(route('admin.villagers.enable', $profile), ['submission_version' => 2])->assertNotFound();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertUnauthorized();
        $challenge = app(VillagerOtp::class)->request($profile->phone);
        $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])->assertForbidden();
        $this->assertDatabaseCount('villager_sessions', 0);
        $this->assertSame(1, VillagerProfile::withTrashed()->count());
        $removedToken = app(VillagerSession::class)->issue($profile->phone);
        $this->withToken($removedToken)->getJson('/api/v1/villager/me')->assertForbidden();
        $this->withToken($removedToken)->postJson('/api/v1/villager/application', $this->details($profile))->assertForbidden();
        $this->assertSame(1, VillagerProfile::withTrashed()->count());
    }

    public function test_stale_or_extra_mutations_cannot_override_newer_changes(): void
    {
        $this->signIn();
        $profile = VillagerProfile::factory()->create();
        $this->put(route('admin.villagers.update', $profile), $this->details($profile))->assertRedirect();
        $this->put(route('admin.villagers.update', $profile), $this->details($profile))->assertConflict();
        foreach (['disable', 'enable'] as $action) {
            $this->post(route('admin.villagers.'.$action, $profile), ['submission_version' => 1])->assertConflict();
            $this->post(route('admin.villagers.'.$action, $profile), ['submission_version' => 2, 'approval_status' => 'approved'])->assertStatus(422);
        }
        $this->delete(route('admin.villagers.destroy', $profile), ['submission_version' => 1])->assertConflict();
        $this->delete(route('admin.villagers.destroy', $profile), ['submission_version' => 2, 'role' => 'super_admin'])->assertStatus(422);
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertConflict();
        $this->assertDatabaseHas('villager_profiles', ['id' => $profile->id, 'deleted_at' => null, 'approval_status' => 'pending', 'submission_version' => 2]);
    }
}
