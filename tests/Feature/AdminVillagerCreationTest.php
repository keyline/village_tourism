<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminVillagerCreationTest extends TestCase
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

    /** @return array<string, mixed> */
    private function details(array $villageIds): array
    {
        $village = Village::query()->findOrFail($villageIds[0]);

        return [
            'first_name' => 'Ramesh', 'last_name' => 'Mandar', 'phone' => '8117970083',
            'state_id' => $village->state_id, 'district_id' => $village->district_id,
            'village_id' => $villageIds[0],
        ];
    }

    private function village(array $attributes = []): Village
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);

        return Village::factory()->create([...['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput'], ...$attributes]);
    }

    public function test_only_super_admin_can_add_a_pending_villager_with_one_location(): void
    {
        $first = $this->village();
        $second = $this->village();
        $data = $this->details([$first->id, $second->id]);

        $this->get(route('admin.villagers.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.villagers.store'), $data)->assertRedirect(route('admin.login'));
        $this->assertDatabaseCount('villager_profiles', 0);

        $this->signIn();
        $this->get(route('admin.villagers.create'))->assertOk()->assertDontSee('Enterprise type')
            ->assertSee('Add enterprise')->assertDontSee('Add villager')
            ->assertSee('id="villager-state"', false)->assertSee('id="villager-district"', false)
            ->assertSee('data-district-id="'.$first->district_id.'"', false);
        $this->post(route('admin.villagers.store'), $data)->assertRedirect()
            ->assertSessionHas('status', 'Enterprise added. Review the registration before approval.');

        $profile = VillagerProfile::query()->firstOrFail();
        $this->assertSame('Ramesh Mandar', $profile->user->name);
        $this->assertSame('villager', $profile->user->role);
        $this->assertSame('pending', $profile->approval_status);
        $this->assertSame($first->id, $profile->village_id);
        $this->assertSame([$first->id], $profile->villages()->orderBy('villages.id')->pluck('villages.id')->all());
        $this->get(route('admin.villagers.show', $profile))->assertOk()->assertSee($first->name);
    }

    public function test_location_and_email_are_optional(): void
    {
        $this->signIn();
        $village = $this->village();
        $data = ['first_name' => 'Ramesh', 'phone' => '8117970083'];
        $this->post(route('admin.villagers.store'), $data)->assertRedirect();
        $profile = VillagerProfile::query()->firstOrFail();
        $this->assertNull($profile->village_id);
        $this->assertNull($profile->user->email);
        $this->get(route('admin.villagers.show', $profile))->assertOk()->assertSee('Not selected');
        $this->post(route('admin.villagers.approve', $profile), ['submission_version' => 1])->assertRedirect();
        $this->assertSame('approved', $profile->fresh()->approval_status);
    }

    public function test_invalid_locations_duplicate_phone_and_unexpected_fields_are_rejected(): void
    {
        $this->signIn();
        $village = $this->village();
        $retired = $this->village(['status' => 'retired']);
        $data = $this->details([$retired->id]);
        $this->post(route('admin.villagers.store'), $data)->assertSessionHasErrors('village_id');
        $otherDistrict = District::query()->create(['state_id' => $village->state_id, 'name' => 'Mayurbhanj']);
        $otherVillage = $this->village(['district_id' => $otherDistrict->id, 'district' => 'Mayurbhanj']);
        $this->post(route('admin.villagers.store'), [...$data, 'village_id' => $otherVillage->id])->assertSessionHasErrors('village_id');
        $this->post(route('admin.villagers.store'), [...$data, 'district_id' => $otherDistrict->id, 'village_id' => $village->id])->assertSessionHasErrors('village_id');
        $data['village_id'] = $village->id;
        foreach (['81179 70083', '+918117970083', '81179-70083', ' 8117970083', '8117970083 ', '811797008a'] as $phone) {
            $this->post(route('admin.villagers.store'), [...$data, 'phone' => $phone])->assertSessionHasErrors('phone');
        }
        $this->post(route('admin.villagers.store'), $data + ['role' => 'super_admin'])->assertStatus(422);
        $this->post(route('admin.villagers.store'), $data)->assertRedirect();
        $this->post(route('admin.villagers.store'), $data)->assertSessionHasErrors('phone');
        $this->assertDatabaseCount('villager_profiles', 1);
    }

    public function test_admin_can_change_email_and_village_without_approving_profile(): void
    {
        $this->signIn();
        $first = $this->village();
        $second = $this->village();
        $this->post(route('admin.villagers.store'), $this->details([$first->id]))->assertRedirect();
        $profile = VillagerProfile::query()->firstOrFail();

        $this->get(route('admin.villagers.edit', $profile))->assertOk()->assertDontSee('Enterprise type')->assertSee('name="village_id"', false);
        $this->put(route('admin.villagers.update', $profile), [
            'name' => 'Ramesh Mandar', 'email' => 'ramesh@example.com', 'address' => '',
            'state_id' => $second->state_id, 'district_id' => $second->district_id, 'village_id' => $second->id,
            'submission_version' => 1,
        ])->assertRedirect();

        $profile->refresh();
        $this->assertSame('ramesh@example.com', $profile->user->email);
        $this->assertSame($second->id, $profile->village_id);
        $this->assertSame([$second->id], $profile->villages()->orderBy('villages.id')->pluck('villages.id')->all());
        $this->assertSame('pending', $profile->approval_status);

        $this->put(route('admin.villagers.update', $profile), [
            'name' => 'Ramesh Mandar', 'email' => '', 'address' => '',
            'state_id' => '', 'district_id' => '', 'village_id' => '', 'submission_version' => 2,
        ])->assertRedirect();
        $this->assertNull($profile->fresh()->village_id);
        $this->assertNull($profile->user->fresh()->email);
        $this->assertCount(0, $profile->villages()->get());
    }
}
