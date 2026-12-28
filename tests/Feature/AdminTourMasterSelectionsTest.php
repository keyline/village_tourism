<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\State;
use App\Models\Tour;
use App\Models\TourType;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminTourMasterSelectionsTest extends TestCase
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
    private function tourData(): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);

        return [
            'name' => 'Village heritage walk',
            'short_description' => 'A community guided walk',
            'description' => 'Explore local heritage with community members.',
            'category_id' => Category::factory()->create(['name' => 'Service'])->id,
            'state_id' => $state->id,
            'district_id' => $district->id,
            'latitude' => 19.1234567, 'longitude' => 82.7654321,
            'village_ids' => [$village->id],
            'types' => ['Cultural'],
        ];
    }

    public function test_add_and_edit_tour_create_and_select_new_master_values(): void
    {
        $this->signIn();
        $data = $this->tourData();
        $this->get(route('admin.tours.create'))->assertOk()
            ->assertSee('Select communities')
            ->assertSee('Select tour types')
            ->assertSee('data-add-option', false)
            ->assertDontSee('Add a new community')
            ->assertDontSee('Add a new tour type');
        $this->get(route('admin.tour-types.index'))->assertOk()->assertSee('Cultural');

        $this->post(route('admin.tours.store'), [
            ...$data, 'types' => [], 'new_community_name' => 'Bhatra', 'new_tour_type_name' => 'Heritage Walk',
        ])->assertRedirect()->assertSessionHasNoErrors();
        $tour = Tour::query()->firstOrFail();
        $this->assertSame(['Heritage Walk'], $tour->types);
        $this->assertSame(['Bhatra'], $tour->communities()->pluck('name')->all());
        $this->assertDatabaseHas('tour_types', ['name' => 'Heritage Walk', 'status' => 'active']);
        $this->get(route('admin.tours.edit', $tour))->assertOk()->assertSee('Heritage Walk')->assertSee('Bhatra');

        $this->put(route('admin.tours.update', $tour), [
            ...$data, 'types' => ['Heritage Walk'], 'community_ids' => $tour->communities()->pluck('communities.id')->all(),
            'new_community_name' => 'Paraja', 'new_tour_type_name' => 'Nature Walk', 'version' => 2,
        ])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame(['Heritage Walk', 'Nature Walk'], $tour->fresh()->types);
        $this->assertSame(['Bhatra', 'Paraja'], $tour->communities()->orderBy('communities.id')->pluck('name')->all());
    }

    public function test_existing_names_are_reused_and_failed_tour_does_not_create_master_values(): void
    {
        $this->signIn();
        $data = $this->tourData();
        Community::factory()->create(['name' => 'Bhatra']);

        $this->post(route('admin.tours.store'), [
            ...$data, 'types' => [], 'new_community_name' => 'Bhatra', 'new_tour_type_name' => 'Cultural',
        ])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertDatabaseCount('tour_types', 3);
        $this->assertSame(1, Community::query()->where('name', 'Bhatra')->count());

        $disabled = TourType::factory()->create(['name' => 'Disabled walk']);
        $disabled->forceFill(['status' => 'disabled'])->save();
        $this->post(route('admin.tours.store'), [
            ...$data, 'name' => 'Another walk', 'new_community_name' => 'Should Roll Back', 'new_tour_type_name' => 'Disabled walk',
        ])->assertSessionHasErrors('new_tour_type_name');
        $this->assertDatabaseMissing('communities', ['name' => 'Should Roll Back']);
        $this->assertSame(1, Tour::query()->count());
    }

    public function test_tour_type_master_is_admin_only_and_used_name_can_be_renamed(): void
    {
        $this->get(route('admin.tour-types.index'))->assertRedirect(route('admin.login'));
        $this->signIn();
        $type = TourType::query()->where('name', 'Cultural')->firstOrFail();
        $this->post(route('admin.tours.store'), $this->tourData())->assertRedirect();
        $this->post(route('admin.tours.deapprove', Tour::query()->firstOrFail()), ['version' => 2])->assertRedirect();
        $this->put(route('admin.tour-types.update', $type), ['version' => $type->fresh()->version, ...['name' => 'Renamed type']])->assertRedirect();
        $this->assertContains('Renamed type', Tour::query()->firstOrFail()->types);
        $this->post(route('admin.tour-types.disable', $type))->assertRedirect();
        $this->get(route('admin.tours.create'))->assertOk()->assertDontSee('value="Cultural"', false);
        $this->post(route('admin.tours.approve', Tour::query()->firstOrFail()), ['version' => 3])->assertConflict();
        $this->post(route('admin.tour-types.enable', $type))->assertRedirect();
        $this->post(route('admin.tours.approve', Tour::query()->firstOrFail()), ['version' => 3])->assertRedirect();

        $this->post(route('admin.tour-types.store'), ['name' => 'Food Trail'])->assertRedirect();
        $this->get(route('admin.tours.create'))->assertOk()->assertSee('Food Trail');
    }
}
