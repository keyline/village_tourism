<?php

namespace Tests\Feature;

use App\Models\Community;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\CommunitySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CommunityManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(): User
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    public function test_community_routes_require_super_admin(): void
    {
        $community = Community::factory()->create();
        $this->get(route('admin.communities.index'))->assertRedirect(route('admin.login'));
        $this->post(route('admin.communities.store'), ['name' => 'Test community'])->assertRedirect(route('admin.login'));
        $this->put(route('admin.communities.update', $community), ['version' => $community->fresh()->version, ...['name' => 'Changed community']])->assertRedirect(route('admin.login'));
        $this->post(route('admin.communities.disable', $community))->assertRedirect(route('admin.login'));
        $this->assertSame('active', $community->fresh()->status);
    }

    public function test_admin_can_add_search_edit_deactivate_and_activate(): void
    {
        $admin = $this->signIn();
        $this->post(route('admin.communities.store'), ['name' => 'Mirgan weavers'])->assertRedirect(route('admin.communities.index'));
        $community = Community::firstOrFail();
        $this->get(route('admin.communities.index', ['search' => 'Mirgan']))->assertOk()->assertSee('Mirgan weavers');
        $this->get(route('admin.communities.index', ['search' => 'Missing']))->assertOk()->assertDontSee('Mirgan weavers');
        $this->put(route('admin.communities.update', $community), ['version' => $community->fresh()->version, ...['name' => 'Bhatra performers']])->assertRedirect(route('admin.communities.index'));
        $this->post(route('admin.communities.disable', $community))->assertRedirect(route('admin.communities.index'));
        $this->assertDatabaseHas('communities', ['id' => $community->id, 'name' => 'Bhatra performers', 'status' => 'disabled', 'disabled_by' => $admin->id]);
        $this->get(route('admin.communities.edit', $community))->assertStatus(409);
        $this->put(route('admin.communities.update', $community), ['version' => $community->fresh()->version, ...['name' => 'Changed community']])->assertStatus(409);
        $this->post(route('admin.communities.enable', $community))->assertRedirect(route('admin.communities.index'));
        $this->assertDatabaseHas('communities', ['id' => $community->id, 'status' => 'active', 'disabled_by' => null]);
    }

    public function test_duplicate_and_unexpected_values_are_rejected(): void
    {
        $this->signIn();
        Community::factory()->create(['name' => 'Mirgan weavers']);
        $this->post(route('admin.communities.store'), ['name' => 'Mirgan weavers'])->assertSessionHasErrors('name');
        $this->post(route('admin.communities.store'), ['name' => '<script>'])->assertSessionHasErrors('name');
        $this->post(route('admin.communities.store'), ['name' => 'Bhatra performers', 'status' => 'active'])->assertStatus(422);
        $this->assertDatabaseCount('communities', 1);
    }

    public function test_tour_column_f_values_seed_as_eleven_individual_names(): void
    {
        $this->seed(CommunitySeeder::class);
        $this->seed(CommunitySeeder::class);

        $this->assertDatabaseCount('communities', 11);
        foreach (['Mirgan weavers', 'Bhatra performers', 'local craft artisans', 'Gadaba and other local communities', 'Local communities', 'Local craft practitioners and performers', 'Local craft and performing communities', 'Local Adivasi communities', 'authorised forest guides', 'Mayurbhanj Chhau gurus, dancers, musicians and craft practitioners', 'Women-led Sabai grass producer groups'] as $name) {
            $this->assertDatabaseHas('communities', ['name' => $name]);
        }
    }
}
