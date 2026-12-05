<?php

namespace Tests\Feature;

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
        return [
            'first_name' => 'Ramesh', 'last_name' => 'Mandar', 'phone' => '8117970083',
            'village_ids' => $villageIds, 'villager_type' => 'Guide Tour Agency',
            'guide_type' => 'Paraja',
        ];
    }

    public function test_only_super_admin_can_add_a_pending_guide_with_multiple_locations(): void
    {
        $first = Village::factory()->create();
        $second = Village::factory()->create();
        $data = $this->details([$first->id, $second->id]);

        $this->get(route('admin.villagers.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.villagers.store'), $data)->assertRedirect(route('admin.login'));
        $this->assertDatabaseCount('villager_profiles', 0);

        $this->signIn();
        $this->get(route('admin.villagers.create'))->assertOk()->assertSee('Guide Type')->assertSee('Bhatra folk music and dance guide / practitioner contact');
        $this->post(route('admin.villagers.store'), $data)->assertRedirect();

        $profile = VillagerProfile::query()->firstOrFail();
        $this->assertSame('Ramesh Mandar', $profile->user->name);
        $this->assertSame('pending', $profile->approval_status);
        $this->assertSame('Guide Tour Agency', $profile->villager_type);
        $this->assertSame('Paraja', $profile->guide_type);
        $this->assertSame([$first->id, $second->id], $profile->villages()->orderBy('villages.id')->pluck('villages.id')->all());
        $this->get(route('admin.villagers.show', $profile))->assertOk()->assertSee($first->name)->assertSee($second->name);
    }

    public function test_other_type_requires_text_and_ignores_guide_type(): void
    {
        $this->signIn();
        $village = Village::factory()->create();
        $data = $this->details([$village->id]);
        $data['villager_type'] = 'Others';
        unset($data['guide_type']);
        $this->post(route('admin.villagers.store'), $data)->assertSessionHasErrors('other_type');
        $data['other_type'] = 'Local storyteller';
        $this->post(route('admin.villagers.store'), $data)->assertRedirect();
        $profile = VillagerProfile::query()->firstOrFail();
        $this->assertSame('Local storyteller', $profile->other_type);
        $this->assertNull($profile->guide_type);
    }

    public function test_invalid_locations_duplicate_phone_and_unexpected_fields_are_rejected(): void
    {
        $this->signIn();
        $village = Village::factory()->create();
        $retired = Village::factory()->create(['status' => 'retired']);
        $data = $this->details([$village->id, $retired->id]);
        $this->post(route('admin.villagers.store'), $data)->assertSessionHasErrors('village_ids.1');
        $data['village_ids'] = [$village->id, $village->id];
        $this->post(route('admin.villagers.store'), $data)->assertSessionHasErrors('village_ids.0');
        $data['village_ids'] = [$village->id];
        $this->post(route('admin.villagers.store'), $data + ['role' => 'super_admin'])->assertStatus(422);
        $this->post(route('admin.villagers.store'), $data)->assertRedirect();
        $this->post(route('admin.villagers.store'), $data)->assertSessionHasErrors('phone');
        $this->assertDatabaseCount('villager_profiles', 1);
    }

    public function test_admin_can_change_type_and_assigned_villages_without_approving_profile(): void
    {
        $this->signIn();
        $first = Village::factory()->create();
        $second = Village::factory()->create();
        $this->post(route('admin.villagers.store'), $this->details([$first->id]))->assertRedirect();
        $profile = VillagerProfile::query()->firstOrFail();

        $this->get(route('admin.villagers.edit', $profile))->assertOk()->assertSee('Guide Type')->assertSee('name="village_ids[]"', false);
        $this->put(route('admin.villagers.update', $profile), [
            'name' => 'Ramesh Mandar', 'address' => '', 'village_ids' => [$first->id, $second->id],
            'villager_type' => 'Others', 'other_type' => 'Local storyteller', 'submission_version' => 1,
        ])->assertRedirect();

        $profile->refresh();
        $this->assertSame('Others', $profile->villager_type);
        $this->assertSame('Local storyteller', $profile->other_type);
        $this->assertNull($profile->guide_type);
        $this->assertSame([$first->id, $second->id], $profile->villages()->orderBy('villages.id')->pluck('villages.id')->all());
        $this->assertSame('pending', $profile->approval_status);
    }
}
