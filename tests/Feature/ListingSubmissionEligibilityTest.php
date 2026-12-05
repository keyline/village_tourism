<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Gate;
use Tests\TestCase;

class ListingSubmissionEligibilityTest extends TestCase
{
    use RefreshDatabase;

    public function test_pending_and_rejected_villagers_cannot_submit_listings(): void
    {
        $pending = VillagerProfile::factory()->create();
        $rejected = VillagerProfile::factory()->create();
        $rejected->forceFill(['approval_status' => 'rejected'])->save();

        $this->assertFalse(Gate::forUser($pending->user)->allows('submit-listing'));
        $this->assertFalse(Gate::forUser($rejected->user)->allows('submit-listing'));
    }

    public function test_only_an_approved_active_villager_in_an_active_village_is_eligible(): void
    {
        $profile = VillagerProfile::factory()->create();
        $profile->forceFill(['approval_status' => 'approved'])->save();

        $this->assertTrue(Gate::forUser($profile->user)->allows('submit-listing'));

        $profile->village->forceFill(['status' => 'retired'])->save();
        $this->assertFalse(Gate::forUser($profile->user)->allows('submit-listing'));

        $profile->village->forceFill(['status' => 'active'])->save();
        $profile->user->forceFill(['is_active' => false])->save();
        $this->assertFalse(Gate::forUser($profile->user->fresh())->allows('submit-listing'));
    }

    public function test_users_without_an_approved_villager_profile_are_ineligible(): void
    {
        $ordinaryUser = User::factory()->create(['role' => 'user']);
        $villagerWithoutProfile = User::factory()->create(['role' => 'villager']);
        $admin = User::factory()->create(['role' => 'super_admin']);

        $this->assertFalse(Gate::forUser($ordinaryUser)->allows('submit-listing'));
        $this->assertFalse(Gate::forUser($villagerWithoutProfile)->allows('submit-listing'));
        $this->assertFalse(Gate::forUser($admin)->allows('submit-listing'));
    }

    public function test_admin_decisions_update_listing_eligibility(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $approved = VillagerProfile::factory()->create();
        $rejected = VillagerProfile::factory()->create();

        $this->assertFalse(Gate::forUser($approved->user)->allows('submit-listing'));
        $this->post(route('admin.villagers.approve', $approved), ['submission_version' => $approved->fresh()->submission_version])->assertRedirect();
        $this->post(route('admin.villagers.reject', $rejected), ['submission_version' => $rejected->fresh()->submission_version])->assertRedirect();

        $this->assertTrue(Gate::forUser($approved->user)->allows('submit-listing'));
        $this->assertFalse(Gate::forUser($rejected->user)->allows('submit-listing'));
        $this->assertDatabaseHas('villager_profiles', ['id' => $approved->id, 'reviewed_by' => $admin->id, 'approval_status' => 'approved']);
        $this->assertDatabaseHas('villager_profiles', ['id' => $rejected->id, 'reviewed_by' => $admin->id, 'approval_status' => 'rejected']);
    }
}
