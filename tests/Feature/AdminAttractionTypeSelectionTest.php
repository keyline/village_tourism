<?php

namespace Tests\Feature;

use App\Models\Attraction;
use App\Models\AttractionType;
use App\Models\District;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminAttractionTypeSelectionTest extends TestCase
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

    private function attractionData(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput']);

        return [
            'name' => 'Village heritage site',
            'short_description' => 'A site with local heritage.',
            'description' => 'Visitors can explore the local heritage site.',
            'state_id' => $state->id,
            'district_id' => $district->id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
            'types' => ['Cultural Heritage'],
        ];
    }

    public function test_add_and_edit_can_save_new_types_from_the_dropdown(): void
    {
        $this->signIn();
        $data = $this->attractionData();
        $this->get(route('admin.attractions.create'))->assertOk()
            ->assertSee('Cultural Heritage')->assertSee('data-add-option', false)
            ->assertSee('name="new_attraction_type_name"', false)
            ->assertDontSee('Add a new attraction type');

        $this->post(route('admin.attractions.store'), [
            ...$data, 'types' => [], 'new_attraction_type_name' => 'Rock Art Heritage',
        ])->assertRedirect()->assertSessionHasNoErrors();
        $attraction = Attraction::query()->firstOrFail();
        $this->assertSame(['Rock Art Heritage'], $attraction->types);
        $this->assertDatabaseHas('attraction_types', ['name' => 'Rock Art Heritage', 'status' => 'active']);
        $this->get(route('admin.attractions.edit', $attraction))->assertOk()->assertSee('Rock Art Heritage');

        $this->put(route('admin.attractions.update', $attraction), [
            ...$data, 'types' => ['Rock Art Heritage'], 'new_attraction_type_name' => 'Living History', 'version' => 2,
        ])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame(['Rock Art Heritage', 'Living History'], $attraction->fresh()->types);
    }

    public function test_existing_type_is_reused_and_inactive_type_is_rejected(): void
    {
        $this->signIn();
        $data = $this->attractionData();
        $this->post(route('admin.attractions.store'), [
            ...$data, 'types' => [], 'new_attraction_type_name' => 'cultural heritage',
        ])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame(['Cultural Heritage'], Attraction::query()->firstOrFail()->types);
        $this->assertSame(1, AttractionType::query()->where('name', 'Cultural Heritage')->count());

        $disabled = AttractionType::factory()->create(['name' => 'Disabled type']);
        $disabled->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.attractions.store'), [
            ...$data, 'name' => 'Another site', 'new_attraction_type_name' => 'Disabled type',
        ])->assertSessionHasErrors('new_attraction_type_name');
        $this->assertSame(1, Attraction::query()->count());
    }

    public function test_attraction_type_master_is_protected_and_used_type_can_be_renamed(): void
    {
        $this->get(route('admin.attraction-types.index'))->assertRedirect(route('admin.login'));
        $this->signIn();
        $data = $this->attractionData();
        $this->get(route('admin.attraction-types.index'))->assertOk()->assertSee('Natural Heritage');
        $this->post(route('admin.attraction-types.store'), ['name' => 'Local Legend'])->assertRedirect();
        $type = AttractionType::query()->where('name', 'Local Legend')->firstOrFail();
        $this->put(route('admin.attraction-types.update', $type), ['version' => $type->fresh()->version, ...['name' => 'Oral History']])->assertRedirect();
        $this->post(route('admin.attraction-types.disable', $type))->assertRedirect();
        $this->assertSame('disabled', $type->fresh()->status);
        $this->post(route('admin.attraction-types.enable', $type))->assertRedirect();
        $this->assertSame('active', $type->fresh()->status);

        $this->post(route('admin.attractions.store'), $data)->assertRedirect();
        $this->post(route('admin.attractions.deapprove', Attraction::query()->firstOrFail()), ['version' => 2])->assertRedirect();
        $attraction = Attraction::query()->firstOrFail();
        $used = AttractionType::query()->where('name', 'Cultural Heritage')->firstOrFail();
        $this->put(route('admin.attraction-types.update', $used), ['version' => $used->fresh()->version, ...['name' => 'Changed']])->assertRedirect();
        $this->assertContains('Changed', Attraction::query()->firstOrFail()->types);
        $this->post(route('admin.attraction-types.disable', $used))->assertRedirect();
        $this->post(route('admin.attractions.approve', $attraction), ['version' => 3])->assertConflict();
    }

    public function test_new_type_is_not_created_when_attraction_validation_fails(): void
    {
        $this->signIn();
        $data = $this->attractionData();
        $this->post(route('admin.attractions.store'), [
            ...$data, 'name' => '', 'new_attraction_type_name' => 'Should not be saved',
        ])->assertSessionHasErrors('name');
        $this->assertDatabaseMissing('attraction_types', ['name' => 'Should not be saved']);

    }
}
