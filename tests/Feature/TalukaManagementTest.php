<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\DistrictSeeder;
use Database\Seeders\HeadquarterSeeder;
use Database\Seeders\TalukaSeeder;
use Database\Seeders\TransportMasterSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TalukaManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $this->seed(TransportMasterSeeder::class);
        $this->seed(HeadquarterSeeder::class);
        $this->seed(DistrictSeeder::class);
    }

    private function signIn(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    /** @return array{state_id: int, district_id: int, name: string} */
    private function talukaData(string $name = 'Kotpad'): array
    {
        $district = District::where('name', 'Koraput')->firstOrFail();

        return ['state_id' => $district->state_id, 'district_id' => $district->id, 'name' => $name];
    }

    public function test_taluka_routes_require_super_admin(): void
    {
        $this->get(route('admin.talukas.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.talukas.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.talukas.store'), $this->talukaData())->assertRedirect(route('admin.login'));
        $this->assertDatabaseCount('talukas', 0);
    }

    public function test_admin_can_add_and_edit_taluka_under_state_and_district(): void
    {
        $this->signIn();
        $this->get(route('admin.talukas.create'))->assertOk()->assertSee('data-state-id=', false)->assertSee('District');
        $this->post(route('admin.talukas.store'), $this->talukaData())->assertRedirect(route('admin.talukas.index'));
        $taluka = Taluka::firstOrFail();

        $this->get(route('admin.talukas.index'))->assertOk()->assertSee('Kotpad')->assertSee('Koraput')->assertSee('Odisha');
        $this->get(route('admin.talukas.edit', $taluka))->assertOk()->assertSee('Kotpad');
        $this->put(route('admin.talukas.update', $taluka), ['version' => $taluka->fresh()->version, ...$this->talukaData('Kundra')])->assertRedirect(route('admin.talukas.index'));
        $this->assertDatabaseHas('talukas', ['id' => $taluka->id, 'name' => 'Kundra', 'district_id' => $taluka->district_id, 'state_id' => $taluka->state_id]);
    }

    public function test_state_and_district_must_match_and_names_must_be_unique_within_district(): void
    {
        $this->signIn();
        $this->post(route('admin.talukas.store'), $this->talukaData())->assertRedirect(route('admin.talukas.index'));
        $this->post(route('admin.talukas.store'), $this->talukaData())->assertSessionHasErrors('name');
        $wrongState = $this->talukaData('Other');
        $wrongState['state_id'] = State::where('name', 'Jharkhand')->value('id');
        $this->post(route('admin.talukas.store'), $wrongState)->assertSessionHasErrors('district_id');
        $unexpected = [...$this->talukaData('Other'), 'status' => 'active'];
        $this->post(route('admin.talukas.store'), $unexpected)->assertStatus(422);
        $this->assertDatabaseCount('talukas', 1);
    }

    public function test_excel_talukas_are_seeded_once(): void
    {
        $this->seed(TalukaSeeder::class);
        $this->seed(TalukaSeeder::class);

        $this->assertDatabaseCount('talukas', 9);
        $this->assertDatabaseHas('talukas', ['name' => 'Kotpad', 'district_id' => District::where('name', 'Koraput')->value('id')]);
        $this->assertDatabaseHas('talukas', ['name' => 'Kusumi', 'district_id' => District::where('name', 'Mayurbhanj')->value('id')]);
    }
}
