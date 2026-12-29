<?php

namespace Tests\Feature;

use App\Models\TouristProfile;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminVillagerOverviewTest extends TestCase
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

    public function test_all_registration_statuses_are_visible_by_default_and_filters_remain_available(): void
    {
        $this->signIn();
        $pending = VillagerProfile::factory()->create();
        $approved = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $rejected = VillagerProfile::factory()->create(['approval_status' => 'rejected']);
        $otherRole = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'user'])->id]);

        $this->get(route('admin.villagers.pending'))->assertOk()
            ->assertViewHas('status', 'all')
            ->assertSee($pending->user->name)->assertSee($approved->user->name)->assertSee($rejected->user->name)
            ->assertDontSee($otherRole->user->name);
        $this->get(route('admin.villagers.pending', ['status' => 'pending']))->assertOk()
            ->assertSee($pending->user->name)->assertDontSee($approved->user->name)->assertDontSee($rejected->user->name);
        $this->get(route('admin.villagers.pending', ['status' => 'approved', 'search' => $approved->user->name]))->assertOk()
            ->assertSee($approved->user->name)->assertDontSee($pending->user->name);
    }

    public function test_both_dashboard_urls_show_live_counts_and_approval_does_not_hide_the_registration(): void
    {
        $this->signIn();
        foreach (['home', 'admin.dashboard'] as $route) {
            $this->get(route($route))->assertOk()->assertViewHas('registeredVillagerCount', 0)->assertViewHas('pendingVillagerCount', 0);
        }
        $registration = VillagerProfile::factory()->create();
        VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'user'])->id]);
        foreach (['home', 'admin.dashboard'] as $route) {
            $this->get(route($route))->assertOk()->assertViewHas('registeredVillagerCount', 1)->assertViewHas('pendingVillagerCount', 1)
                ->assertSee('Registered enterprises')->assertSee('Pending enterprise approvals')
                ->assertSee(route('admin.villagers.pending', ['status' => 'pending']))->assertSee('Review applications');
        }
        $this->post(route('admin.villagers.approve', $registration), ['submission_version' => 1])->assertRedirect();
        foreach (['home', 'admin.dashboard'] as $route) {
            $this->get(route($route))->assertOk()->assertViewHas('registeredVillagerCount', 1)->assertViewHas('pendingVillagerCount', 0)
                ->assertSee('No applications awaiting review')->assertDontSee('Awaiting villager records');
        }
        $this->get(route('admin.villagers.pending'))->assertOk()->assertSee($registration->user->name);
    }

    public function test_dashboard_counts_registered_tourists_and_links_to_current_management_pages(): void
    {
        $this->signIn();
        $admin = User::query()->where('role', 'super_admin')->firstOrFail();
        foreach (['active', 'deactivated'] as $status) {
            $profile = new TouristProfile(['user_id' => User::factory()->create(['role' => 'tourist'])->id, 'phone' => '9000000001', 'address' => 'Test address']);
            $profile->forceFill(['created_by' => $admin->id, 'status' => $status])->save();
        }
        $otherRole = new TouristProfile(['user_id' => User::factory()->create(['role' => 'user'])->id, 'phone' => '9000000002', 'address' => 'Other profile']);
        $otherRole->forceFill(['created_by' => $admin->id])->save();

        foreach (['home', 'admin.dashboard'] as $name) {
            $this->get(route($name))->assertOk()->assertViewHas('registeredTouristCount', 2)
                ->assertViewHas('pendingListingCount', 0)->assertSee('No listings awaiting review')
                ->assertSee(route('admin.tourists.index'))->assertDontSee('Reports &amp; insights', false)
                ->assertSee('Refresh the page to update counts.')
                ->assertDontSee('Awaiting tourist records')->assertDontSee('Upcoming');
        }
    }

    public function test_navigation_badge_counts_only_pending_villagers_across_admin_pages(): void
    {
        $this->signIn();
        VillagerProfile::factory()->create();
        VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'villager', 'is_active' => false])->id]);
        VillagerProfile::factory()->create(['approval_status' => 'approved']);
        VillagerProfile::factory()->create(['approval_status' => 'rejected']);
        VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'user'])->id]);
        VillagerProfile::factory()->create()->delete();

        foreach (['home', 'admin.dashboard', 'admin.villages.index', 'admin.villagers.pending'] as $route) {
            $response = $this->get(route($route))->assertOk()
                ->assertSee('aria-label="2 pending enterprise requests"', false);

            $this->assertSame(2, substr_count($response->getContent(), 'class="nav-count"'));
        }
    }

    public function test_navigation_badge_updates_after_review_or_removal_and_hides_at_zero(): void
    {
        $this->signIn();
        $approved = VillagerProfile::factory()->create();
        $rejected = VillagerProfile::factory()->create();
        $removed = VillagerProfile::factory()->create();

        $this->get(route('admin.villages.index'))->assertOk()->assertSee('aria-label="3 pending enterprise requests"', false);
        $this->post(route('admin.villagers.approve', $approved), ['submission_version' => 1])->assertRedirect();
        $this->get(route('admin.villages.index'))->assertOk()->assertSee('aria-label="2 pending enterprise requests"', false);
        $this->post(route('admin.villagers.reject', $rejected), ['submission_version' => 1, 'rejection_reason' => 'Please update your address.'])->assertRedirect();
        $this->get(route('admin.villages.index'))->assertOk()->assertSee('aria-label="1 pending enterprise request"', false);
        $this->delete(route('admin.villagers.destroy', $removed), ['submission_version' => 1])->assertRedirect();
        $this->get(route('admin.villages.index'))->assertOk()->assertDontSee('class="nav-count"', false);
    }

    public function test_guests_cannot_access_villager_totals_or_registration_details(): void
    {
        $registration = VillagerProfile::factory()->create();
        $this->get(route('home'))->assertOk()->assertViewIs('admin.login-scenic')->assertDontSee($registration->user->name)->assertDontSee('class="nav-count"', false);
        $this->get(route('admin.dashboard'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.villagers.pending'))->assertRedirect(route('admin.login'));
    }
}
