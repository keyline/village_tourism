<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReportPagesTest extends TestCase
{
    use RefreshDatabase;

    public function test_reports_are_protected_and_do_not_expose_registration_contact_data(): void
    {
        VillagerProfile::factory()->create(['phone' => '9876543210', 'address' => 'Private address']);

        $this->get(route('admin.reports.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.reports.show', 'pending-approvals'))
            ->assertRedirect(route('admin.login'))->assertDontSee('9876543210')->assertDontSee('Private address');

        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        $this->get(route('admin.reports.show', 'pending-approvals'))
            ->assertOk()->assertDontSee('9876543210')->assertDontSee('Private address');
    }

    public function test_each_report_renders_its_filters_and_empty_state(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        $this->get(route('admin.reports.index'))->assertOk()->assertSee('Pending approvals')->assertSee('Listings by category')
            ->assertDontSee('Tourist registrations per event')->assertSee('Enquiries per villager');

        foreach (['pending-approvals', 'listings-by-category', 'enquiries-per-villager'] as $report) {
            $this->get(route('admin.reports.show', ['report' => $report, 'search' => 'Demo', 'from' => '2026-12-01', 'to' => '2026-12-31']))
                ->assertOk()->assertSee('Apply filters')->assertSee('No report data available yet.')
                ->assertSee('2026-12-01')->assertSee('2026-12-31');
        }

        $this->get(route('admin.reports.show', 'unknown'))->assertNotFound();
        $this->get(route('admin.reports.show', 'event-registrations'))->assertNotFound();
    }
}
