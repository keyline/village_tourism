<?php

namespace Tests\Feature;

use App\Models\OfferingType;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\OfferingTypeSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class OfferingTypeManagementTest extends TestCase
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

    public function test_offering_type_routes_require_super_admin(): void
    {
        $type = OfferingType::create(['name' => 'Handloom']);
        $this->get(route('admin.offering-types.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.offering-types.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.offering-types.store'), ['name' => 'Textile'])->assertRedirect(route('admin.login'));
        $this->put(route('admin.offering-types.update', $type), ['version' => $type->fresh()->version, ...['name' => 'Bamboo']])->assertRedirect(route('admin.login'));
        $this->assertSame('Handloom', $type->fresh()->name);
    }

    public function test_admin_can_add_search_and_edit_an_offering_type(): void
    {
        $this->signIn();
        $this->post(route('admin.offering-types.store'), ['name' => 'Handloom'])->assertRedirect(route('admin.offering-types.index'));
        $type = OfferingType::query()->where('name', 'Handloom')->firstOrFail();
        $this->get(route('admin.offering-types.index', ['search' => 'Hand']))->assertOk()->assertSee('Handloom');
        $this->get(route('admin.offering-types.index', ['search' => 'Missing']))->assertOk()->assertDontSee('Handloom');
        $this->get(route('admin.offering-types.edit', $type))->assertOk()->assertSee('Handloom');
        $this->put(route('admin.offering-types.update', $type), ['version' => $type->fresh()->version, ...['name' => 'Textile']])->assertRedirect(route('admin.offering-types.index'));
        $this->assertDatabaseHas('offering_types', ['id' => $type->id, 'name' => 'Textile']);
    }

    public function test_duplicate_and_unexpected_values_are_rejected(): void
    {
        $this->signIn();
        OfferingType::create(['name' => 'Handloom']);
        $this->post(route('admin.offering-types.store'), ['name' => 'Handloom'])->assertSessionHasErrors('name');
        $this->post(route('admin.offering-types.store'), ['name' => '<script>'])->assertSessionHasErrors('name');
        $this->post(route('admin.offering-types.store'), ['name' => 'Bamboo', 'status' => 'active'])->assertStatus(422);
        $this->assertDatabaseCount('offering_types', 2);
    }

    public function test_excel_values_and_local_business_type_seed_as_individual_names(): void
    {
        $this->seed(OfferingTypeSeeder::class);
        $this->seed(OfferingTypeSeeder::class);

        $this->assertSame(['id', 'name', 'status', 'disabled_at', 'disabled_by', 'version'], Schema::getColumnListing('offering_types'));
        $this->assertDatabaseCount('offering_types', 18);
        $this->assertDatabaseHas('offering_types', ['name' => 'Sabai Craft', 'status' => 'active']);
        foreach (['Handloom', 'Textile', 'Wood craft', 'Terracotta', 'Pottery', 'Bamboo', 'Grass craft', 'Natural fibre', 'Jewellery', 'Performing arts', 'Natural fibre craft', 'Basketry', 'Mats', 'Metal craft', 'Dokra casting', 'Dance', 'Music'] as $name) {
            $this->assertDatabaseHas('offering_types', ['name' => $name]);
        }
    }
}
