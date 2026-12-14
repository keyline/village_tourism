<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class VillagerContactRegistrationTest extends TestCase
{
    use RefreshDatabase;

    private function token(): string
    {
        return app(VillagerSession::class)->issue('9876543210');
    }

    /** @return array{State, District, Village} */
    private function location(): array
    {
        $state = State::query()->firstOrCreate(['name' => 'Odisha']);
        $district = District::create(['name' => 'Koraput', 'state_id' => $state->id]);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);

        return [$state, $district, $village];
    }

    public function test_verified_phone_can_register_with_only_first_name_and_appear_in_admin(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $token = $this->token();
        $response = $this->withToken($token)->postJson('/api/v1/villager/application', [
            'first_name' => 'Sita', 'submission_version' => 0,
        ])->assertCreated()->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.email', null)->assertJsonPath('data.state', null)
            ->assertJsonPath('data.district', null)->assertJsonPath('data.village', null)
            ->assertJsonCount(0, 'data.villages')->assertJsonPath('data.phone', '9876543210');
        $profile = VillagerProfile::findOrFail($response->json('data.id'));
        $this->assertSame('villager', $profile->user->role);
        $this->assertDatabaseCount('village_villager_profile', 0);
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()->assertJsonPath('data.application.name', 'Sita');
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->get(route('admin.villagers.index', ['search' => 'Sita']))->assertOk()->assertSee('Sita');
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertRedirect();
        $challenge = $this->postJson('/api/v1/villager/otp', ['phone' => $profile->phone])->assertOk()->json('data');
        $token = $this->postJson('/api/v1/villager/otp/verify', ['challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code']])
            ->assertOk()->assertJsonPath('data.application.status', 'approved')->assertJsonPath('data.application.village', null)->json('data.token');
        $this->withToken($token)->postJson('/api/v1/villager/application', ['first_name' => 'Changed', 'submission_version' => 1])->assertConflict();
    }

    public function test_optional_state_and_district_are_saved_without_requiring_a_village(): void
    {
        [$state, $district] = $this->location();
        $token = $this->token();
        $this->withToken($token)->postJson('/api/v1/villager/application', [
            'first_name' => 'Sita', 'email' => 'sita@example.test', 'state_id' => $state->id, 'submission_version' => 0,
        ])->assertCreated()->assertJsonPath('data.email', 'sita@example.test')
            ->assertJsonPath('data.state.state_id', $state->id)->assertJsonPath('data.district', null);
        $profile = VillagerProfile::firstOrFail();
        $profile->forceFill(['approval_status' => 'rejected'])->save();
        $this->withToken($token)->postJson('/api/v1/villager/application', [
            'first_name' => 'Sita', 'email' => 'sita@example.test', 'state_id' => $state->id, 'district_id' => $district->id, 'submission_version' => 1,
        ])->assertOk()->assertJsonPath('data.district.id', $district->id)->assertJsonPath('data.village', null);
        $this->assertDatabaseHas('villager_profiles', ['state_id' => $state->id, 'district_id' => $district->id, 'village_id' => null]);
    }

    public function test_single_village_and_email_can_be_cleared_when_a_rejected_application_is_resubmitted(): void
    {
        [$state, $district, $village] = $this->location();
        $token = $this->token();
        $this->withToken($token)->postJson('/api/v1/villager/application', [
            'first_name' => 'Sita', 'last_name' => 'Das', 'email' => 'sita@example.test',
            'state_id' => $state->id, 'district_id' => $district->id, 'village_id' => $village->id, 'submission_version' => 0,
        ])->assertCreated()->assertJsonPath('data.village.id', $village->id)->assertJsonCount(1, 'data.villages');
        $profile = VillagerProfile::firstOrFail();
        $profile->forceFill(['approval_status' => 'rejected', 'rejection_reason' => 'Please update details.'])->save();
        $this->withToken($token)->postJson('/api/v1/villager/application', [
            'first_name' => 'Sita', 'last_name' => '', 'email' => null, 'state_id' => null, 'district_id' => null, 'village_id' => null, 'submission_version' => 1,
        ])->assertOk()->assertJsonPath('data.status', 'pending')->assertJsonPath('data.submission_version', 2)
            ->assertJsonPath('data.email', null)->assertJsonPath('data.state', null)->assertJsonPath('data.district', null)
            ->assertJsonPath('data.village', null)->assertJsonPath('data.rejection_reason', null)->assertJsonCount(0, 'data.villages');
        $this->assertDatabaseCount('villager_profiles', 1);
        $this->assertDatabaseCount('village_villager_profile', 0);
        $this->withToken($token)->postJson('/api/v1/villager/application', ['first_name' => 'Sita', 'submission_version' => 2])->assertConflict();
    }

    public function test_invalid_email_parent_locations_and_protected_fields_are_rejected(): void
    {
        [$state, $district, $village] = $this->location();
        $other = State::query()->firstOrCreate(['name' => 'Jharkhand']);
        User::factory()->create(['email' => 'taken@example.test', 'role' => 'tourist']);
        $token = $this->token();
        $this->withToken($token)->postJson('/api/v1/villager/application', [
            'first_name' => 'Sita', 'submission_version' => 0, 'email' => 'taken@example.test',
        ])->assertUnprocessable()
            ->assertJsonPath('errors.email.0', 'This email is already linked to an account. Use another email or leave this field blank.');
        foreach ([
            ['email' => 'invalid'], ['district_id' => $district->id],
            ['state_id' => $other->id, 'district_id' => $district->id],
            ['state_id' => $state->id, 'village_id' => $village->id],
            ['state_id' => $state->id, 'district_id' => $district->id, 'village_id' => 99999],
            ['phone' => '9000000001'], ['approval_status' => 'approved'], ['user_id' => 1],
        ] as $invalid) {
            $this->withToken($token)->postJson('/api/v1/villager/application', ['first_name' => 'Sita', 'submission_version' => 0, ...$invalid])->assertUnprocessable();
        }
        $district->forceFill(['status' => 'inactive'])->save();
        $this->withToken($token)->postJson('/api/v1/villager/application', ['first_name' => 'Sita', 'submission_version' => 0, 'state_id' => $state->id, 'district_id' => $district->id])->assertUnprocessable();
        $this->assertDatabaseCount('villager_profiles', 0);
    }

    public function test_registration_requires_a_verified_phone_session(): void
    {
        $this->postJson('/api/v1/villager/application', ['first_name' => 'Sita', 'submission_version' => 0])->assertUnauthorized();
    }

    public function test_location_masters_include_active_districts_without_villages(): void
    {
        $state = State::query()->firstOrCreate(['name' => 'Odisha']);
        $district = District::create(['name' => 'Koraput', 'state_id' => $state->id]);
        $inactive = District::create(['name' => 'Hidden', 'state_id' => $state->id]);
        $inactive->forceFill(['status' => 'inactive'])->save();
        $this->getJson('/api/v1/registration-locations?state=Odisha')->assertOk()
            ->assertJsonFragment(['state_id' => $state->id, 'id' => 'odisha', 'name' => 'Odisha'])->assertJsonCount(1, 'data.districts')
            ->assertJsonPath('data.districts.0.id', $district->id)->assertJsonCount(0, 'data.villages');
    }
}
