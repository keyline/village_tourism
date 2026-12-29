<?php

namespace Tests\Feature;

use App\Models\User;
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

        $this->get(route('admin.talukas.index'))->assertOk()
            ->assertSee('class="master-menu"', false)
            ->assertSee('master-menu-trigger active', false)
            ->assertSee('Master</span>', false)
            ->assertDontSee('Listing Category')
            ->assertDontSee('/admin/categories', false)
            ->assertSee('aria-current="page"', false);

        $this->get(route('admin.villagers.index'))->assertOk()
            ->assertSee('class="master-menu"', false)
            ->assertDontSee('master-menu-trigger active', false)
            ->assertSee('Enterprises')
            ->assertSee('<span>Listing</span>', false)
            ->assertDontSee('Announcements')
            ->assertDontSee('Reports');
    }

    public function test_directory_and_tours_require_super_admin(): void
    {
        VillagerProfile::factory()->create(['phone' => '9876543210']);

        $this->get(route('admin.villagers.index'))->assertRedirect(route('admin.login'))->assertDontSee('9876543210');
        $this->get(route('admin.tours.index'))->assertRedirect(route('admin.login'));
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

    public function test_listing_navigation_groups_the_six_modules_without_a_listing_page(): void
    {
        $this->signIn();
        $sections = ['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local-businesses'];
        foreach ($sections as $section) {
            $response = $this->get(route('admin.'.$section.'.index'))->assertOk()
                ->assertSee('class="master-menu listing-menu"', false)
                ->assertSee('listing-menu-trigger active', false)
                ->assertSee('href="'.route('admin.'.$section.'.index').'"', false);
            $this->assertMatchesRegularExpression('/<details class="master-menu listing-menu"[^>]*\bopen\b/', $response->getContent());
        }

        $response = $this->get(route('admin.villagers.index'))->assertOk()
            ->assertSee('class="master-menu listing-menu"', false)
            ->assertSee('<span>Listing</span>', false);
        $this->assertDoesNotMatchRegularExpression('/<details class="master-menu listing-menu"[^>]*\bopen\b/', $response->getContent());
        $this->get('/admin/listings')->assertNotFound();
    }
}
