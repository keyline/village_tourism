<?php

namespace Tests\Feature;

use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AnnouncementFormPageTest extends TestCase
{
    use RefreshDatabase;

    public function test_only_super_admin_can_view_the_unsendable_announcement_form(): void
    {
        $this->get(route('admin.announcements.create'))->assertRedirect(route('admin.login'));

        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        $this->get(route('admin.announcements.create'))->assertOk()
            ->assertSee('name="title"', false)->assertSee('name="message"', false)
            ->assertSee('All approved, active villagers')->assertSee('Sending is unavailable in this UI preview.')
            ->assertSee('type="button" disabled', false);

        $this->post(route('admin.announcements.create'), ['title' => 'Test', 'message' => 'Message'])->assertStatus(405);
    }
}
