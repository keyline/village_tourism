<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\AccommodationTypeSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class AccommodationTypeManagementTest extends TestCase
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

    public function test_only_super_admin_can_manage_accommodation_types(): void
    {
        $type = AccommodationType::create(['name' => 'Hotel']);
        $this->get(route('admin.accommodation-types.index'))->assertRedirect(route('admin.login'));
        $this->get(route('admin.accommodation-types.create'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.accommodation-types.store'), ['name' => 'Resort'])->assertRedirect(route('admin.login'));
        $this->put(route('admin.accommodation-types.update', $type), ['version' => $type->fresh()->version, ...['name' => 'Lodge']])->assertRedirect(route('admin.login'));
        $this->assertSame('Hotel', $type->fresh()->name);
    }

    public function test_admin_can_add_search_and_edit_a_type(): void
    {
        $this->signIn();
        $this->post(route('admin.accommodation-types.store'), ['name' => 'Hotel'])->assertRedirect(route('admin.accommodation-types.index'));
        $type = AccommodationType::firstOrFail();
        $this->get(route('admin.accommodation-types.index', ['search' => 'Hot']))->assertOk()->assertSee('Hotel');
        $this->get(route('admin.accommodation-types.index', ['search' => 'Missing']))->assertOk()->assertDontSee('Hotel');
        $this->get(route('admin.accommodation-types.edit', $type))->assertOk()->assertSee('Hotel');
        $this->put(route('admin.accommodation-types.update', $type), ['version' => $type->fresh()->version, ...['name' => 'Resort']])->assertRedirect(route('admin.accommodation-types.index'));
        $this->assertDatabaseHas('accommodation_types', ['id' => $type->id, 'name' => 'Resort']);
    }

    public function test_type_names_are_unique_and_unexpected_fields_are_rejected(): void
    {
        $this->signIn();
        AccommodationType::create(['name' => 'Hotel']);
        $this->post(route('admin.accommodation-types.store'), ['name' => 'Hotel'])->assertSessionHasErrors('name');
        $this->post(route('admin.accommodation-types.store'), ['name' => '<script>'])->assertSessionHasErrors('name');
        $this->post(route('admin.accommodation-types.store'), ['name' => 'Resort', 'status' => 'active'])->assertStatus(422);
        $this->assertDatabaseCount('accommodation_types', 1);
    }

    public function test_six_types_seed_once_in_an_id_and_name_only_table(): void
    {
        $this->seed(AccommodationTypeSeeder::class);
        $this->seed(AccommodationTypeSeeder::class);

        $this->assertSame(['id', 'name', 'status', 'disabled_at', 'disabled_by', 'version'], Schema::getColumnListing('accommodation_types'));
        $this->assertDatabaseCount('accommodation_types', 6);
        foreach (['Hotel', 'Homestay', 'Guest House', 'Resort', 'Lodge', 'Farm Stay'] as $name) {
            $this->assertDatabaseHas('accommodation_types', ['name' => $name]);
        }
    }
}
