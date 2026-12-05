<?php

namespace Tests\Feature;

use App\Models\TouristProfile;
use App\Models\User;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class AdminTouristTest extends TestCase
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

    /** @return array<string, string> */
    private function details(): array
    {
        return ['name' => 'Ananya Sen', 'email' => 'ananya@example.test', 'phone' => '+91 9876543210', 'address' => 'Main Street, Koraput, Odisha'];
    }

    public function test_tourist_account_can_be_added_edited_and_deactivated_without_review(): void
    {
        $data = $this->details();
        $this->get(route('admin.tourists.index'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.tourists.store'), $data)->assertRedirect(route('admin.login'));
        $this->signIn();
        $this->get(route('admin.tourists.create'))->assertOk()->assertSee('Tourist name');
        $this->post(route('admin.tourists.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $tourist = TouristProfile::query()->firstOrFail();
        $this->assertSame('tourist', $tourist->user->role);
        $this->assertTrue($tourist->user->is_active);
        $this->assertSame('active', $tourist->status);
        $this->get(route('admin.tourists.index'))->assertOk()->assertSee($data['email']);
        $this->get(route('admin.tourists.show', $tourist))->assertOk()->assertSee($data['address']);
        $this->assertFalse(Route::has('admin.tourists.approve'));
        $this->assertFalse(Route::has('admin.tourists.deapprove'));
        $this->get(route('admin.tourists.show', $tourist))->assertDontSee('Approve tourist')->assertDontSee('Deapprove tourist');
        $this->put(route('admin.tourists.update', $tourist), [...$data, 'name' => 'Ananya Das', 'version' => 1])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame('active', $tourist->fresh()->status);
        $this->assertSame('Ananya Das', $tourist->user->fresh()->name);
        $this->assertTrue($tourist->user->fresh()->is_active);
        $this->post(route('admin.tourists.deactivate', $tourist), ['version' => 1])->assertConflict();
        $this->post(route('admin.tourists.deactivate', $tourist), ['version' => 2])->assertRedirect();
        $this->get(route('admin.tourists.edit', $tourist))->assertConflict();
        $this->assertFalse($tourist->user->fresh()->is_active);
        $this->assertSame('deactivated', $tourist->fresh()->status);
        $this->assertDatabaseCount('tourist_reviews', 0);
    }

    public function test_validation_prevents_duplicate_email_and_mass_assignment(): void
    {
        $this->signIn();
        $data = $this->details();
        User::factory()->create(['email' => $data['email']]);
        $this->post(route('admin.tourists.store'), $data)->assertSessionHasErrors('email');
        $this->post(route('admin.tourists.store'), [...$data, 'email' => 'new@example.test', 'role' => 'super_admin'])->assertStatus(422);
        $this->post(route('admin.tourists.store'), [...$data, 'email' => 'new@example.test', 'phone' => 'abc'])->assertSessionHasErrors('phone');
        $this->assertDatabaseCount('tourist_profiles', 0);
    }
}
