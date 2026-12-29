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
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class VillagerRegistrationFieldsTest extends TestCase
{
    use RefreshDatabase;

    private function location(array $attributes = []): Village
    {
        $state = State::query()->firstOrCreate(['name' => $attributes['state'] ?? 'Odisha']);
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => $attributes['district'] ?? 'Angul']);

        return Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id,
            'state' => $state->name, 'district' => $district->name, ...$attributes]);
    }

    /** @return array<string, mixed> */
    private function details(array $ids): array
    {
        return [
            'first_name' => 'Sita', 'last_name' => 'Das',
            'villager_type' => 'Guide Tour Agency', 'guide_type' => 'Paraja',
            'state_id' => Village::findOrFail($ids[0])->state_id,
            'district_id' => Village::findOrFail($ids[0])->district_id,
            'village_ids' => $ids, 'submission_version' => 0,
        ];
    }

    public function test_registration_choices_require_verification_and_match_the_web_options(): void
    {
        $this->getJson('/api/v1/villager/registration-options')->assertUnauthorized();
        $token = app(VillagerSession::class)->issue('9876543210');
        $this->withToken($token)->getJson('/api/v1/villager/registration-options')->assertOk()
            ->assertExactJson(['data' => [
                'villager_types' => [
                    ['value' => 'Guide Tour Agency', 'detail_field' => 'guide_type'],
                    ['value' => 'Others', 'detail_field' => 'other_type'],
                ],
                'guide_types' => VillagerProfile::GUIDE_TYPES,
            ]]);
        $this->assertDatabaseCount('villager_profiles', 0);
    }

    public function test_verified_phone_registers_the_web_fields_and_multiple_active_locations_for_review(): void
    {
        $first = $this->location(['state' => 'Odisha']);
        $second = $this->location(['state' => 'Odisha']);
        $token = app(VillagerSession::class)->issue('9876543210');
        $response = $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$second->id, $first->id]))
            ->assertCreated()->assertJsonPath('data.name', 'Sita Das')
            ->assertJsonPath('data.phone', '9876543210')->assertJsonPath('data.address', null)
            ->assertJsonPath('data.village.id', $second->id)->assertJsonCount(2, 'data.villages')
            ->assertJsonPath('data.villages.0.id', $second->id)
            ->assertJsonPath('data.guide_type', 'Paraja')->assertJsonPath('data.other_type', null)
            ->assertJsonPath('data.status', 'pending');
        $profile = VillagerProfile::findOrFail($response->json('data.id'));
        $this->assertSame('villager', $profile->user->role);
        $this->assertDatabaseHas('village_villager_profile', ['villager_profile_id' => $profile->id, 'village_id' => $first->id]);
        $this->assertDatabaseHas('village_villager_profile', ['villager_profile_id' => $profile->id, 'village_id' => $second->id]);
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()
            ->assertJsonPath('data.application.villager_type', 'Guide Tour Agency')
            ->assertJsonCount(2, 'data.application.villages');
        $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$first->id]))->assertConflict();
        $this->assertDatabaseCount('villager_profiles', 1);
    }

    public function test_modern_registration_from_phone_verification_appears_for_admin_review_and_restores_approval(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $first = $this->location();
        $second = $this->location();
        $second->update(['state' => 'Old state name', 'district' => 'Old district name']);
        $challenge = $this->postJson('/api/v1/villager/otp', ['phone' => '9876543210'])->assertOk()->json('data');
        $token = $this->postJson('/api/v1/villager/otp/verify', [
            'challenge_id' => $challenge['challenge_id'], 'code' => $challenge['local_code'],
        ])->assertOk()->assertJsonPath('data.application', null)->json('data.token');
        $this->withToken($token)->getJson('/api/v1/villager/registration-options')->assertOk();
        $response = $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$second->id, $first->id]))
            ->assertCreated()->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.village.state', 'Odisha')->assertJsonPath('data.village.district', 'Angul')
            ->assertJsonPath('data.village.state_id', $first->state_id)->assertJsonPath('data.village.district_id', $first->district_id);
        $profile = VillagerProfile::findOrFail($response->json('data.id'));
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->get(route('admin.villagers.index', ['search' => 'Sita Das']))->assertOk()->assertSee('Sita Das')->assertSee($first->name)->assertSee($second->name);
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertRedirect();
        $this->withToken($token)->getJson('/api/v1/villager/me')->assertOk()
            ->assertJsonPath('data.application.status', 'approved')->assertJsonCount(2, 'data.application.villages')
            ->assertJsonPath('data.application.village.state', 'Odisha');
        $this->assertDatabaseCount('villager_application_reviews', 1);
    }

    public function test_other_type_and_optional_last_name_can_be_submitted_without_an_address(): void
    {
        $village = $this->location();
        $token = app(VillagerSession::class)->issue('9876543210');
        $this->withToken($token)->postJson('/api/v1/villager/application', [
            ...$this->details([$village->id]), 'last_name' => '',
            'villager_type' => 'Others', 'other_type' => 'Local storyteller',
        ])->assertCreated()->assertJsonPath('data.name', 'Sita')
            ->assertJsonPath('data.other_type', 'Local storyteller')->assertJsonPath('data.guide_type', null);
        $this->assertDatabaseHas('villager_profiles', ['villager_type' => 'Others', 'other_type' => 'Local storyteller', 'address' => null]);
    }

    #[DataProvider('invalidFields')]
    public function test_invalid_web_registration_fields_are_rejected_without_creating_a_profile(string $field, mixed $value, string $error): void
    {
        $village = $this->location();
        $token = app(VillagerSession::class)->issue('9876543210');
        $response = $this->withToken($token)->postJson('/api/v1/villager/application', [
            ...$this->details([$village->id]), $field => $value,
        ])->assertUnprocessable()->assertJsonValidationErrors($error);
        if ($error === 'villager_type') {
            $response->assertJsonPath('errors.villager_type.0', 'The selected enterprise type is invalid.');
        }
        $this->assertDatabaseCount('villager_profiles', 0);
    }

    /** @return array<string, array{string, mixed, string}> */
    public static function invalidFields(): array
    {
        return [
            'missing first name' => ['first_name', '', 'first_name'],
            'long first name' => ['first_name', str_repeat('a', 41), 'first_name'],
            'long last name' => ['last_name', str_repeat('a', 41), 'last_name'],
            'missing state' => ['state_id', null, 'state_id'],
            'missing district' => ['district_id', null, 'district_id'],
            'unknown type' => ['villager_type', 'Admin', 'villager_type'],
            'missing guide' => ['guide_type', null, 'guide_type'],
            'unknown guide' => ['guide_type', 'Unknown', 'guide_type'],
            'missing locations' => ['village_ids', [], 'village_ids'],
            'nonexistent location' => ['village_ids', [999999], 'village_ids.0'],
            'non-list locations' => ['village_ids', ['invalid' => 1], 'village_ids'],
            'missing other description' => ['villager_type', 'Others', 'other_type'],
            'overlong other description' => ['other_type', str_repeat('a', 101), 'other_type'],
        ];
    }

    public function test_duplicate_inactive_and_forged_identity_or_approval_fields_are_rejected(): void
    {
        $active = $this->location();
        $inactive = $this->location(['status' => 'retired']);
        $token = app(VillagerSession::class)->issue('9876543210');
        $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$active->id, $active->id]))
            ->assertUnprocessable()->assertJsonValidationErrors('village_ids.0');
        $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$active->id, $inactive->id]))
            ->assertUnprocessable()->assertJsonValidationErrors('village_ids.1');
        foreach (['phone' => '9123456789', 'approval_status' => 'approved', 'user_id' => 1] as $field => $value) {
            $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$active->id]) + [$field => $value])->assertUnprocessable();
        }
        $this->assertDatabaseCount('villager_profiles', 0);
    }

    public function test_locations_must_belong_to_the_selected_active_state_and_district(): void
    {
        $first = $this->location();
        $otherDistrict = $this->location(['district' => 'Koraput']);
        $otherState = $this->location(['state' => 'Jharkhand', 'district' => 'Dumka']);
        $token = app(VillagerSession::class)->issue('9876543210');
        foreach ([$otherDistrict, $otherState] as $other) {
            $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$first->id, $other->id]))
                ->assertUnprocessable()->assertJsonValidationErrors('village_ids.1');
        }
        $this->withToken($token)->postJson('/api/v1/villager/application', [
            ...$this->details([$first->id]), 'district_id' => $otherState->district_id,
        ])->assertUnprocessable()->assertJsonValidationErrors('district_id');
        District::findOrFail($first->district_id)->forceFill(['status' => 'inactive'])->save();
        $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$first->id]))
            ->assertUnprocessable()->assertJsonValidationErrors('district_id');
        State::findOrFail($first->state_id)->forceFill(['status' => 'inactive'])->save();
        $this->withToken($token)->postJson('/api/v1/villager/application', $this->details([$first->id]))
            ->assertUnprocessable()->assertJsonValidationErrors('state_id');
        $this->assertDatabaseCount('villager_profiles', 0);
    }

    public function test_rejected_resubmission_replaces_locations_and_type_without_self_approval(): void
    {
        $profile = VillagerProfile::factory()->create(['phone' => '9876543210', 'approval_status' => 'rejected', 'rejection_reason' => 'Choose the correct type.']);
        $profile->villages()->sync([$profile->village_id]);
        $village = $this->location();
        $token = app(VillagerSession::class)->issue($profile->phone);
        $data = [...$this->details([$village->id]), 'submission_version' => 1, 'villager_type' => 'Others', 'other_type' => 'Homestay host'];
        $this->withToken($token)->postJson('/api/v1/villager/application', $data)->assertOk()
            ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.submission_version', 2)
            ->assertJsonPath('data.rejection_reason', null)->assertJsonPath('data.guide_type', null)
            ->assertJsonPath('data.village.id', $village->id);
        $this->assertDatabaseMissing('village_villager_profile', ['villager_profile_id' => $profile->id, 'village_id' => $profile->village_id]);
        $this->assertDatabaseCount('villager_profiles', 1);
    }
}
