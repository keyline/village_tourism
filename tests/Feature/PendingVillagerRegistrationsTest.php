<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PendingVillagerRegistrationsTest extends TestCase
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

    public function test_pending_registration_details_require_super_admin(): void
    {
        VillagerProfile::factory()->create(['phone' => '9876543210', 'address' => 'Private Lane']);

        $this->get(route('admin.villagers.pending', ['status' => 'pending']))
            ->assertRedirect(route('admin.login'))
            ->assertDontSee('9876543210')
            ->assertDontSee('Private Lane');
    }

    public function test_pending_page_shows_requested_fields_only_for_pending_villagers(): void
    {
        $this->signIn();
        $village = Village::factory()->create(['name' => 'Lake Village', 'district' => 'Angul', 'state' => 'Odisha']);
        $pendingUser = User::factory()->create(['name' => 'Meera Das', 'role' => 'villager']);
        VillagerProfile::factory()->create([
            'user_id' => $pendingUser->id,
            'village_id' => $village->id,
            'address' => '12 River Road',
            'phone' => '9876543210',
        ]);
        $reviewed = VillagerProfile::factory()->create(['address' => 'Reviewed Address']);
        $reviewed->forceFill(['approval_status' => 'approved'])->save();
        VillagerProfile::factory()->create(['user_id' => User::factory()->create(['role' => 'user'])->id, 'address' => 'Other Role Address']);

        $this->get(route('admin.villagers.pending', ['status' => 'pending']))
            ->assertOk()
            ->assertSee('Meera Das')
            ->assertSee('12 River Road')
            ->assertSee('9876543210')
            ->assertSee('Lake Village')
            ->assertSee('Angul, Odisha')
            ->assertDontSee('Reviewed Address')
            ->assertDontSee('Other Role Address');
    }

    public function test_pending_page_escapes_personal_data_and_keeps_retired_village_reference(): void
    {
        $this->signIn();
        $village = Village::factory()->create(['name' => '<Village>']);
        $village->forceFill(['status' => 'retired', 'retired_at' => now()])->save();
        $user = User::factory()->create(['name' => '<script>alert(1)</script>', 'role' => 'villager']);
        VillagerProfile::factory()->create(['user_id' => $user->id, 'village_id' => $village->id, 'address' => '<Private>']);

        $this->get(route('admin.villagers.pending', ['status' => 'pending']))
            ->assertOk()
            ->assertSee('&lt;script&gt;', false)
            ->assertSee('&lt;Village&gt;', false)
            ->assertSee('&lt;Private&gt;', false)
            ->assertDontSee('<script>alert(1)</script>', false);
    }
}
