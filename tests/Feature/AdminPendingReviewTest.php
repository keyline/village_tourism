<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class AdminPendingReviewTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    public function test_pending_menu_is_private_to_active_super_admins(): void
    {
        $this->get(route('admin.local-businesses.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.pending-listings.index'))->assertRedirect(route('admin.login'));
        foreach ([['villager', true], ['super_admin', false]] as [$role, $active]) {
            $user = User::factory()->create(['role' => $role, 'is_active' => $active]);
            $this->withCookie('admin_token', app(AdminToken::class)->issue($user))->get(route('admin.local-businesses.index'))->assertRedirect(route('admin.login'));
            $this->get(route('admin.pending-listings.index'))->assertRedirect(route('admin.login'));
        }
    }

    public function test_pending_menu_counts_on_page_load_and_has_no_background_refresh_endpoint(): void
    {
        VillagerProfile::factory()->create();
        VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        $this->get(route('admin.local-businesses.index'))->assertOk()
            ->assertSee('aria-label="2 villagers"', false)
            ->assertSee('data-pending-panel-count="villagers">1</span>', false)
            ->assertSee('Refresh the page to update counts.')
            ->assertDontSee('data-pending-initial', false)
            ->assertDontSee('data-endpoint=', false);
        $this->assertFalse(Route::has('admin.pending-reviews'));
    }
}
