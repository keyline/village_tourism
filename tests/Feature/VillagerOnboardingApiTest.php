<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class VillagerOnboardingApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function token(string $phone = '9876543210'): string
    {
        $challenge = $this->postJson('/api/v1/villager/otp', ['phone' => $phone])->assertOk()->json('data');

        return $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])
            ->assertOk()->assertJsonPath('data.phone', $phone)->json('data.token');
    }

    public function test_phone_registration_admin_review_and_rejected_resubmission_are_connected(): void
    {
        $this->freezeTime();
        $village = Village::factory()->create();
        $token = $this->token();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()->assertJsonPath('data.application', null);
        $details = ['name' => 'Sita', 'address' => 'Artisans Lane, near the school', 'village_id' => $village->id, 'submission_version' => 0];
        $response = $this->withToken($token)->postJson('/api/v1/villager/application', $details)->assertCreated()
            ->assertJsonPath('data.phone', '9876543210')->assertJsonPath('data.status', 'pending')->assertJsonPath('data.submission_version', 1);
        $profile = VillagerProfile::findOrFail($response->json('data.id'));
        $this->assertSame('villager', $profile->user->role);
        $this->assertNull($profile->user->email);
        $this->withToken($token)->postJson('/api/v1/villager/application', $details)->assertConflict();

        $submittedAt = $response->json('data.submitted_at');
        $this->travel(10)->minutes();
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->get(route('admin.villagers.pending'))->assertOk()->assertSee('Sita');
        $this->post(route('admin.villagers.reject', $profile), ['submission_version' => 1, 'rejection_reason' => 'Add a landmark.'])->assertRedirect();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()->assertJsonPath('data.application.status', 'rejected')->assertJsonPath('data.application.rejection_reason', 'Add a landmark.')->assertJsonPath('data.application.submitted_at', $submittedAt);

        $this->travel(10)->minutes();
        $details['submission_version'] = 1;
        $details['address'] = 'Artisans Lane, beside the village school';
        $this->withToken($token)->postJson('/api/v1/villager/application', $details)->assertOk()->assertJsonPath('data.status', 'pending')->assertJsonPath('data.submission_version', 2)->assertJsonPath('data.rejection_reason', null);
        $this->assertTrue($profile->fresh()->submitted_at->greaterThan($profile->created_at));
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertConflict();
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 2])->assertRedirect();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()->assertJsonPath('data.application.status', 'approved');
        $this->assertDatabaseCount('villager_profiles', 1);
        $this->assertDatabaseCount('villager_application_reviews', 2);
        $this->assertDatabaseHas('villager_application_reviews', ['submission_version' => 1, 'reason' => 'Add a landmark.']);
        $this->withToken($token)->postJson('/api/v1/villager/application', $details)->assertConflict();
        $this->get(route('admin.villagers.pending', ['status' => 'approved', 'search' => 'Sita']))->assertOk()->assertSee('Sita');
        $this->get(route('admin.villagers.show', $profile))->assertOk()->assertSee('Review history')->assertSee('Add a landmark.');
    }

    public function test_authentication_validation_and_phone_ownership_cannot_be_bypassed(): void
    {
        $this->getJson('/api/v1/villager/me')->assertUnauthorized();
        $this->postJson('/api/v1/villager/application', [])->assertUnauthorized();
        $profile = VillagerProfile::factory()->create(['phone' => '9000000001']);
        $token = $this->token();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()->assertJsonPath('data.application', null)->assertDontSee($profile->address);
        $village = Village::factory()->create();
        $data = ['name' => 'New villager', 'address' => 'Near the village school', 'village_id' => $village->id, 'submission_version' => 0];
        foreach (['phone' => '9000000001', 'approval_status' => 'approved', 'user_id' => $profile->user_id] as $key => $value) {
            $this->withToken($token)->postJson('/api/v1/villager/application', $data + [$key => $value])->assertUnprocessable();
        }
        $this->withToken($token)->postJson('/api/v1/villager/application', [])->assertUnprocessable()->assertJsonValidationErrors(['name', 'address', 'village_id', 'submission_version']);
        $village->forceFill(['status' => 'retired'])->save();
        $this->withToken($token)->postJson('/api/v1/villager/application', $data)->assertUnprocessable()->assertJsonValidationErrors('village_id');
        $this->assertDatabaseCount('villager_profiles', 1);
        $this->assertSame('pending', $profile->fresh()->approval_status);
    }

    public function test_login_loads_existing_application_and_logout_revokes_its_token(): void
    {
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210', 'approval_status' => 'approved']);
        $token = $this->token();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()->assertJsonPath('data.application.name', $profile->user->name)->assertJsonPath('data.application.status', 'approved');
        $this->assertDatabaseMissing('villager_sessions', ['token_hash' => $token]);
        $this->withToken($token)->deleteJson('/api/v1/villager/session')->assertOk();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertUnauthorized();
        $this->assertDatabaseCount('villager_profiles', 1);
    }

    public function test_expired_and_inactive_sessions_cannot_access_the_application(): void
    {
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210']);
        $token = app(VillagerSession::class)->issue($profile->phone);
        $profile->user->forceFill(['is_active' => false])->save();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertForbidden();
        $profile->user->forceFill(['is_active' => true])->save();
        DB::table('villager_sessions')->update(['expires_at' => now()->subSecond()]);
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertUnauthorized();
        $this->assertSame('pending', $profile->fresh()->approval_status);
    }
}
