<?php

namespace Tests\Feature;

use App\Http\Resources\AppBannerResource;
use App\Models\AppBanner;
use App\Models\State;
use App\Models\User;
use App\Services\AdminToken;
use Database\Seeders\AppBannerSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Tests\TestCase;

class AppBannerTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    private function signIn(string $role = 'super_admin'): User
    {
        $admin = User::factory()->create(['role' => $role, 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        return $admin;
    }

    /** @return array<string, mixed> */
    private function details(): array
    {
        return ['eyebrow' => 'VILLAGE STORIES', 'title' => "Small villages.\nBig discoveries.", 'tagline' => 'Meet the people behind the traditions.', 'button_text' => 'Discover villages', 'destination' => 'villages', 'sort_order' => 2, 'status' => 'active'];
    }

    public function test_admin_routes_require_an_active_super_admin(): void
    {
        $banner = AppBanner::factory()->create();
        foreach (['admin.app-banners.index', 'admin.app-banners.create', 'admin.app-banners.edit', 'admin.app-banners.image'] as $route) {
            $this->get(route($route, $banner))->assertRedirect(route('admin.login'));
        }
        $this->post(route('admin.app-banners.store'), $this->details())->assertRedirect(route('admin.login'));
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'version' => 1])->assertRedirect(route('admin.login'));
        $user = $this->signIn('tourist');
        $this->get(route('admin.app-banners.index'))->assertRedirect(route('admin.login'));
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'version' => 1])->assertRedirect(route('admin.login'));
        $user->update(['role' => 'super_admin', 'is_active' => false]);
        $this->get(route('admin.app-banners.index'))->assertRedirect(route('admin.login'));
        $this->assertSame(1, AppBanner::query()->count());
    }

    public function test_admin_creates_edits_orders_and_hides_banners_without_rebuilding_the_app(): void
    {
        Storage::fake('local');
        $admin = $this->signIn();
        $this->get(route('admin.app-banners.create'))->assertOk()->assertSee('App Settings')->assertSee('App preview')->assertSee('Tagline (optional)');
        $this->post(route('admin.app-banners.store'), [...$this->details(), 'image' => UploadedFile::fake()->image('village.png', 1200, 675)])
            ->assertRedirect(route('admin.app-banners.index'))->assertSessionHasNoErrors();
        $banner = AppBanner::query()->firstOrFail();
        $this->assertSame($admin->id, $banner->created_by);
        $this->assertSame($admin->id, $banner->updated_by);
        Storage::disk('local')->assertExists($banner->image_path);
        $this->get(route('admin.app-banners.index'))->assertOk()->assertSee('Small villages.')->assertSee('App Settings');
        $this->get(route('admin.app-banners.image', $banner))->assertOk()->assertHeader('Content-Type', 'image/jpeg')->assertHeader('X-Content-Type-Options', 'nosniff');
        $api = $this->getJson(route('api.v1.app-banners.index'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.title', "Small villages.\nBig discoveries.");
        $imageUrl = $api->json('data.0.image_url');
        $this->get($imageUrl)->assertOk();
        $this->get(route('admin.app-banners.edit', $banner))->assertOk()->assertSee('value="1"', false);
        $path = $banner->image_path;
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'title' => 'New local stories', 'destination' => 'attractions', 'sort_order' => 0, 'version' => 1])->assertRedirect()->assertSessionHasNoErrors();
        $banner->refresh();
        $this->assertSame($path, $banner->image_path);
        $this->assertSame(2, $banner->version);
        $this->getJson(route('api.v1.app-banners.index'))->assertJsonPath('data.0.title', 'New local stories')->assertJsonPath('data.0.destination', 'attractions')->assertJsonPath('data.0.version', 2);
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'status' => 'inactive', 'version' => 2])->assertRedirect()->assertSessionHasNoErrors();
        $this->getJson(route('api.v1.app-banners.index'))->assertJsonCount(0, 'data');
        $this->get($imageUrl)->assertNotFound();
        $this->get(route('admin.app-banners.image', $banner))->assertOk();
        $this->get(route('admin.app-banners.edit', $banner))->assertOk();
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'status' => 'active', 'version' => 3])->assertRedirect();
        $this->getJson(route('api.v1.app-banners.index'))->assertJsonCount(1, 'data');
    }

    public function test_image_replacement_removes_old_files_and_stale_edits_leave_no_new_files(): void
    {
        Storage::fake('local');
        $this->signIn();
        $this->post(route('admin.app-banners.store'), [...$this->details(), 'image' => UploadedFile::fake()->image('old.jpg')])->assertRedirect();
        $banner = AppBanner::query()->firstOrFail();
        $path = $banner->image_path;
        $oldUrl = $this->getJson(route('api.v1.app-banners.index'))->json('data.0.image_url');
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'version' => 1, 'image' => UploadedFile::fake()->image('new.webp')])->assertRedirect()->assertSessionHasNoErrors();
        $banner->refresh();
        $this->assertNotSame($path, $banner->image_path);
        Storage::disk('local')->assertMissing($path);
        Storage::disk('local')->assertExists($banner->image_path);
        $newUrl = $this->getJson(route('api.v1.app-banners.index'))->json('data.0.image_url');
        $this->assertNotSame($oldUrl, $newUrl);
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'version' => 1, 'title' => 'Stale change', 'image' => UploadedFile::fake()->image('stale.jpg')])->assertConflict();
        $this->assertSame(1, count(Storage::disk('local')->allFiles('app-banners')));
        $this->assertNotSame('Stale change', $banner->fresh()->title);
    }

    public function test_public_banner_api_is_ordered_and_exposes_only_display_fields(): void
    {
        $later = AppBanner::factory()->create(['sort_order' => 10]);
        $first = AppBanner::factory()->create(['sort_order' => 0]);
        AppBanner::factory()->create(['status' => 'inactive', 'sort_order' => 0]);
        $response = $this->getJson(route('api.v1.app-banners.index'))->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('data.0.id', $first->id)->assertJsonPath('data.1.id', $later->id);
        $this->assertSame(['id', 'eyebrow', 'title', 'tagline', 'button_text', 'destination', 'image_url', 'version'], array_keys($response->json('data.0')));
        URL::forceRootUrl('http://localhost/village_tourism');
        try {
            $resource = (new AppBannerResource($first->refresh()))->resolve(request());
            $this->assertSame('/village_tourism/api/v1/app-settings/banners/'.$first->id.'/image?v=1', $resource['image_url']);
        } finally {
            URL::forceRootUrl(null);
        }
    }

    public function test_invalid_text_destinations_images_and_unexpected_fields_are_rejected(): void
    {
        Storage::fake('local');
        $this->signIn();
        $path = route('admin.app-banners.store');
        $this->post($path, $this->details())->assertSessionHasErrors('image');
        foreach ([
            ['destination' => 'https://evil.example'],
            ['title' => '<script>alert(1)</script>'],
            ['button_text' => str_repeat('x', 41)],
            ['sort_order' => -1],
            ['status' => 'published'],
            ['image' => UploadedFile::fake()->create('bad.svg', 1, 'image/svg+xml')],
            ['image' => UploadedFile::fake()->create('broken.jpg', 1, 'image/jpeg')],
            ['image' => UploadedFile::fake()->image('large.jpg')->size(5121)],
        ] as $invalid) {
            $this->post($path, [...$this->details(), 'image' => UploadedFile::fake()->image('banner.jpg'), ...$invalid])->assertSessionHasErrors(array_key_first($invalid));
        }
        $this->post($path, [...$this->details(), 'image' => UploadedFile::fake()->image('banner.jpg'), 'created_by' => 1])->assertUnprocessable();
        $this->assertDatabaseCount('app_banners', 0);
        $this->assertSame([], Storage::disk('local')->allFiles('app-banners'));
    }

    public function test_seeded_banners_are_editable_and_reseeding_preserves_admin_changes(): void
    {
        Storage::fake('local');
        $this->seed(AppBannerSeeder::class);
        $this->assertDatabaseCount('app_banners', 2);
        $banner = AppBanner::query()->orderBy('sort_order')->firstOrFail();
        $this->assertSame('villages', $banner->destination);
        Storage::disk('local')->assertExists($banner->image_path);
        $banner->update(['title' => 'Admin edited title', 'status' => 'inactive']);
        $this->seed(AppBannerSeeder::class);
        $this->assertDatabaseCount('app_banners', 2);
        $this->assertSame('Admin edited title', $banner->fresh()->title);
        $this->getJson(route('api.v1.app-banners.index'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.destination', 'offerings');
    }

    public function test_state_filtering_and_duplicate_display_orders_are_deterministic(): void
    {
        $this->freezeTime();
        $odisha = State::query()->where('name', 'Odisha')->firstOrFail();
        $jharkhand = State::query()->where('name', 'Jharkhand')->firstOrFail();
        $shared = AppBanner::factory()->create(['sort_order' => 0, 'created_at' => now()->subDays(3)]);
        $sharedTie = AppBanner::factory()->create(['sort_order' => 0, 'created_at' => $shared->created_at]);
        $newer = AppBanner::factory()->create(['state_id' => $odisha->id, 'sort_order' => 0]);
        $earlier = AppBanner::factory()->create(['state_id' => $odisha->id, 'sort_order' => 0, 'created_at' => now()->subDay()]);
        $otherState = AppBanner::factory()->create(['state_id' => $jharkhand->id, 'sort_order' => 0]);
        $laterOrder = AppBanner::factory()->create(['state_id' => $odisha->id, 'sort_order' => 1, 'created_at' => now()->subDays(5)]);
        AppBanner::factory()->create(['state_id' => $odisha->id, 'sort_order' => 0, 'status' => 'inactive']);

        $odishaIds = $this->getJson(route('api.v1.app-banners.index', ['state_id' => $odisha->id]))->assertOk()->json('data.*.id');
        $this->assertSame([$earlier->id, $newer->id, $shared->id, $sharedTie->id, $laterOrder->id], $odishaIds);
        $jharkhandIds = $this->getJson(route('api.v1.app-banners.index', ['state_id' => $jharkhand->id]))->assertOk()->json('data.*.id');
        $this->assertSame([$otherState->id, $shared->id, $sharedTie->id], $jharkhandIds);
        $this->assertSame([$shared->id, $sharedTie->id], $this->getJson(route('api.v1.app-banners.index'))->assertOk()->json('data.*.id'));
    }

    public function test_admin_assigns_changes_and_clears_a_banner_state_and_preview_follows_it(): void
    {
        Storage::fake('local');
        $this->signIn();
        $odisha = State::query()->where('name', 'Odisha')->firstOrFail();
        $jharkhand = State::query()->where('name', 'Jharkhand')->firstOrFail();
        $this->post(route('admin.app-banners.store'), [...$this->details(), 'state_id' => $odisha->id, 'image' => UploadedFile::fake()->image('odisha.jpg')])
            ->assertRedirect()->assertSessionHasNoErrors();
        $banner = AppBanner::query()->firstOrFail();
        $this->assertSame($odisha->id, $banner->state_id);
        $this->get(route('admin.app-banners.edit', $banner))->assertOk()->assertSee('name="state_id"', false)->assertSee('data-region="odisha"', false)->assertSee('earlier-created banners first');
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'state_id' => $jharkhand->id, 'version' => 1])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame($jharkhand->id, $banner->fresh()->state_id);
        $this->assertSame(2, $banner->fresh()->version);
        $this->getJson(route('api.v1.app-banners.index', ['state_id' => $odisha->id]))->assertOk()->assertJsonCount(0, 'data');
        $this->getJson(route('api.v1.app-banners.index', ['state_id' => $jharkhand->id]))->assertJsonPath('data.0.id', $banner->id);
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'state_id' => '', 'version' => 2])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertNull($banner->fresh()->state_id);
        $this->getJson(route('api.v1.app-banners.index'))->assertJsonPath('data.0.id', $banner->id);
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'state_id' => $odisha->id, 'version' => 1])->assertConflict();
        $this->assertNull($banner->fresh()->state_id);
    }

    public function test_admin_list_filters_include_shared_banners_and_preserve_filter_in_pagination(): void
    {
        $this->signIn();
        $odisha = State::query()->where('name', 'Odisha')->firstOrFail();
        $jharkhand = State::query()->where('name', 'Jharkhand')->firstOrFail();
        $shared = AppBanner::factory()->create();
        $regional = AppBanner::factory()->count(16)->create(['state_id' => $odisha->id]);
        $other = AppBanner::factory()->create(['state_id' => $jharkhand->id]);
        $response = $this->get(route('admin.app-banners.index', ['state' => $odisha->id]))->assertOk()->assertSee('Show banners for');
        $banners = $response->viewData('banners');
        $this->assertSame(17, $banners->total());
        $this->assertSame($regional->take(15)->modelKeys(), $banners->getCollection()->modelKeys());
        $this->assertStringContainsString('state='.$odisha->id, $banners->nextPageUrl());
        $pageTwo = $this->get(route('admin.app-banners.index', ['state' => $odisha->id, 'page' => 2]))->assertOk()->viewData('banners');
        $this->assertSame([$regional->last()->id, $shared->id], $pageTwo->getCollection()->modelKeys());
        $both = $this->get(route('admin.app-banners.index', ['state' => 'both']))->assertOk()->viewData('banners');
        $this->assertSame([$shared->id], $both->getCollection()->modelKeys());
        $all = $this->get(route('admin.app-banners.index'))->assertOk()->viewData('banners');
        $this->assertSame(18, $all->total());
    }

    public function test_invalid_or_disabled_state_targets_are_rejected_and_existing_disabled_targets_are_preserved(): void
    {
        Storage::fake('local');
        $this->signIn();
        $odisha = State::query()->where('name', 'Odisha')->firstOrFail();
        $banner = AppBanner::factory()->create(['state_id' => $odisha->id]);
        State::query()->whereKey($odisha->id)->update(['status' => 'inactive']);
        foreach ([-1, 0, 999999, 'odisha', [$odisha->id], $odisha->id] as $invalid) {
            $this->post(route('admin.app-banners.store'), [...$this->details(), 'state_id' => $invalid, 'image' => UploadedFile::fake()->image('banner.jpg')])->assertSessionHasErrors('state_id');
            $this->getJson(route('api.v1.app-banners.index', ['state_id' => $invalid]))->assertUnprocessable()->assertJsonValidationErrors('state_id');
        }
        $this->get(route('admin.app-banners.index', ['state' => 'bad']))->assertSessionHasErrors('state');
        $this->assertDatabaseCount('app_banners', 1);
        $this->assertSame([], Storage::disk('local')->allFiles('app-banners'));
        $this->get(route('admin.app-banners.edit', $banner))->assertOk()->assertSee('Odisha (inactive)')->assertSee('data-region="odisha"', false);
        $this->put(route('admin.app-banners.update', $banner), [...$this->details(), 'state_id' => $odisha->id, 'status' => 'inactive', 'version' => 1])->assertRedirect()->assertSessionHasNoErrors();
        $this->assertSame($odisha->id, $banner->fresh()->state_id);
        $this->assertSame('inactive', $banner->fresh()->status);
        $this->getJson(route('api.v1.app-banners.index'))->assertOk()->assertJsonCount(0, 'data');
    }
}
