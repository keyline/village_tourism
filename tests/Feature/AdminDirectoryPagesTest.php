<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminDirectoryPagesTest extends TestCase
{
    use RefreshDatabase;

    private function signIn(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    public function test_master_navigation_expands_on_master_pages_and_keeps_other_sections_separate(): void
    {
        $this->signIn();

        $this->get(route('admin.categories.index'))->assertOk()
            ->assertSee('class="master-menu"', false)
            ->assertSee('master-menu-trigger active', false)
            ->assertSee('Master</span>', false)
            ->assertSee('Listing Category Master')
            ->assertSee('aria-current="page"', false);

        $this->get(route('admin.villagers.index'))->assertOk()
            ->assertSee('class="master-menu"', false)
            ->assertDontSee('master-menu-trigger active', false)
            ->assertSee('Villagers')
            ->assertSee('Listings')
            ->assertSee('Announcements')
            ->assertSee('Reports');
    }

    public function test_directory_and_listings_require_super_admin(): void
    {
        VillagerProfile::factory()->create(['phone' => '9876543210']);

        $this->get(route('admin.villagers.index'))->assertRedirect(route('admin.login'))->assertDontSee('9876543210');
        $this->get(route('admin.listings.index'))->assertRedirect(route('admin.login'));
    }

    public function test_villager_directory_search_and_status_filters(): void
    {
        $this->signIn();
        $pending = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['name' => 'Demo Pending', 'role' => 'villager'])->id]);
        $approved = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['name' => 'Demo Approved', 'role' => 'villager'])->id]);
        $approved->forceFill(['approval_status' => 'approved'])->save();
        $rejected = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['name' => 'Demo Rejected', 'role' => 'villager'])->id]);
        $rejected->forceFill(['approval_status' => 'rejected'])->save();
        $inactive = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['name' => 'Demo Inactive', 'role' => 'villager', 'is_active' => false])->id]);
        VillagerProfile::factory()->create(['user_id' => User::factory()->create(['name' => 'Other Role', 'role' => 'user'])->id]);

        $this->get(route('admin.villagers.index'))->assertOk()
            ->assertSee('Demo Pending')->assertSee('Demo Approved')->assertSee('Demo Rejected')->assertSee('Demo Inactive')->assertDontSee('Other Role');
        $this->get(route('admin.villagers.index', ['status' => 'pending']))->assertOk()->assertSee('Demo Pending')->assertDontSee('Demo Inactive')->assertDontSee('Demo Approved');
        $this->get(route('admin.villagers.index', ['status' => 'approved']))->assertOk()->assertSee('Demo Approved')->assertDontSee('Demo Rejected');
        $this->get(route('admin.villagers.index', ['status' => 'rejected']))->assertOk()->assertSee('Demo Rejected')->assertDontSee('Demo Approved');
        $this->get(route('admin.villagers.index', ['status' => 'deactivated']))->assertOk()->assertSee('Demo Inactive')->assertDontSee('Demo Pending');
        $this->get(route('admin.villagers.index', ['search' => 'Demo Approved']))->assertOk()->assertSee(route('admin.villagers.show', $approved))->assertDontSee(route('admin.villagers.show', $pending));
        $this->get(route('admin.villagers.index', ['village' => $rejected->village_id]))->assertOk()->assertSee(route('admin.villagers.show', $rejected))->assertDontSee(route('admin.villagers.show', $inactive));
    }

    public function test_listing_page_renders_filters_and_honest_empty_state(): void
    {
        $this->signIn();
        $village = Village::factory()->create(['name' => 'Demo Village']);
        $category = Category::factory()->create(['name' => 'Demo Category']);
        $owner = VillagerProfile::factory()->create(['user_id' => User::factory()->create(['name' => 'Demo Owner', 'role' => 'villager'])->id]);

        $this->get(route('admin.listings.index', ['type' => 'stay', 'village' => $village->id, 'category' => $category->id, 'owner' => $owner->id, 'status' => 'pending']))
            ->assertOk()->assertSee('Demo Village')->assertSee('Demo Category')->assertSee('Demo Owner')
            ->assertSee('No listings yet. Listing records will appear here when listing management is added.');
    }
}
