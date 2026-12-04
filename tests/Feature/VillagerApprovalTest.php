<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class VillagerApprovalTest extends TestCase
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

    public function test_detail_and_decisions_require_super_admin(): void
    {
        $registration = VillagerProfile::factory()->create(['phone' => '9876543210']);

        $this->get(route('admin.villagers.show', $registration))->assertRedirect(route('admin.login'))->assertDontSee('9876543210');
        $this->post(route('admin.villagers.approve', $registration))->assertRedirect(route('admin.login'));
        $this->post(route('admin.villagers.reject', $registration), ['rejection_reason' => 'No'])->assertRedirect(route('admin.login'));
        $this->assertDatabaseHas('villager_profiles', ['id' => $registration->id, 'approval_status' => 'pending']);
    }

    public function test_admin_can_approve_once_and_review_is_recorded(): void
    {
        $admin = $this->signIn();
        $registration = VillagerProfile::factory()->create();

        $this->get(route('admin.villagers.pending'))->assertOk()->assertSee(route('admin.villagers.show', $registration));
        $this->get(route('admin.villagers.show', $registration))->assertOk()->assertSee('Approve')->assertSee('Reject registration');
        $this->post(route('admin.villagers.approve', $registration))->assertRedirect(route('admin.villagers.show', $registration));

        $this->assertDatabaseHas('villager_profiles', ['id' => $registration->id, 'approval_status' => 'approved', 'reviewed_by' => $admin->id, 'rejection_reason' => null]);
        $this->assertNotNull($registration->fresh()->reviewed_at);
        $reviewedAt = $registration->fresh()->reviewed_at;
        $this->get(route('admin.villagers.show', $registration))->assertOk()->assertSee('Approved')->assertSee($admin->name)->assertDontSee('Reject registration');
        $this->get(route('admin.villagers.pending'))->assertOk()->assertDontSee($registration->user->name);
        $this->travel(1)->minutes();
        $this->post(route('admin.villagers.approve', $registration))->assertStatus(409);
        $this->post(route('admin.villagers.reject', $registration), ['rejection_reason' => 'Later'])->assertStatus(409);
        $this->assertSame('approved', $registration->fresh()->approval_status);
        $this->assertTrue($reviewedAt->equalTo($registration->fresh()->reviewed_at));
        $this->assertNull($registration->fresh()->rejection_reason);
    }

    public function test_admin_can_reject_with_optional_reason_and_cannot_decide_twice(): void
    {
        $admin = $this->signIn();
        $registration = VillagerProfile::factory()->create();
        $second = VillagerProfile::factory()->create();

        $this->post(route('admin.villagers.reject', $registration), ['rejection_reason' => '<Needs clarification>'])
            ->assertRedirect(route('admin.villagers.show', $registration));
        $this->assertDatabaseHas('villager_profiles', ['id' => $registration->id, 'approval_status' => 'rejected', 'reviewed_by' => $admin->id, 'rejection_reason' => '<Needs clarification>']);
        $reviewedAt = $registration->fresh()->reviewed_at;
        $this->get(route('admin.villagers.show', $registration))->assertOk()->assertSee('&lt;Needs clarification&gt;', false)->assertDontSee('<Needs clarification>', false);
        $this->travel(1)->minutes();
        $this->post(route('admin.villagers.reject', $registration), ['rejection_reason' => 'Changed'])->assertStatus(409);
        $this->post(route('admin.villagers.approve', $registration))->assertStatus(409);
        $this->assertSame('<Needs clarification>', $registration->fresh()->rejection_reason);
        $this->assertTrue($reviewedAt->equalTo($registration->fresh()->reviewed_at));

        $this->post(route('admin.villagers.reject', $second))->assertRedirect(route('admin.villagers.show', $second));
        $this->assertDatabaseHas('villager_profiles', ['id' => $second->id, 'approval_status' => 'rejected', 'rejection_reason' => null]);
    }

    public function test_validation_and_ineligible_accounts_block_approval(): void
    {
        $this->signIn();
        $registration = VillagerProfile::factory()->create();
        $this->post(route('admin.villagers.reject', $registration), ['rejection_reason' => str_repeat('A', 1001)])->assertSessionHasErrors('rejection_reason');
        $this->post(route('admin.villagers.reject', $registration), ['rejection_reason' => ['Invalid']])->assertSessionHasErrors('rejection_reason');
        $this->post(route('admin.villagers.reject', $registration), ['approval_status' => 'approved'])->assertStatus(422);
        $this->post(route('admin.villagers.approve', $registration), ['reviewed_by' => 1])->assertStatus(422);
        $this->assertSame('pending', $registration->fresh()->approval_status);

        $registration->village->forceFill(['status' => 'retired'])->save();
        $this->get(route('admin.villagers.show', $registration))->assertOk()->assertDontSee('>Approve</button>', false);
        $this->post(route('admin.villagers.approve', $registration))->assertStatus(409);
        $this->post(route('admin.villagers.reject', $registration))->assertRedirect(route('admin.villagers.show', $registration));

        $inactive = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'villager', 'is_active' => false])->id]);
        $this->post(route('admin.villagers.approve', $inactive))->assertStatus(409);
        $this->assertSame('pending', $inactive->fresh()->approval_status);
    }

    public function test_non_villager_profile_cannot_be_reviewed(): void
    {
        $this->signIn();
        $registration = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'user'])->id]);

        $this->get(route('admin.villagers.show', $registration))->assertNotFound();
        $this->post(route('admin.villagers.approve', $registration))->assertNotFound();
    }
}
