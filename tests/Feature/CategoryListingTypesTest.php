<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Listing;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminToken;
use App\Services\VillagerSession;
use Illuminate\Foundation\Testing\RefreshDatabase;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CategoryListingTypesTest extends TestCase
{
    use RefreshDatabase;

    private function signInAdmin(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin']);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    public function test_admin_can_select_multiple_listing_types_and_edit_them(): void
    {
        $this->signInAdmin();
        $this->post(route('admin.categories.store'), ['name' => 'Music', 'listing_types' => ['event', 'service']])
            ->assertRedirect(route('admin.categories.index'));
        $category = Category::firstOrFail();
        $this->assertSame(['event', 'service'], $category->listing_types);
        $this->get(route('admin.categories.edit', $category))->assertOk()
            ->assertSee('value="event" checked', false)->assertSee('value="service" checked', false)
            ->assertDontSee('value="product" checked', false);
        $this->getJson(route('api.v1.categories.index'))->assertOk()
            ->assertJsonPath('data.0.listing_types', ['event', 'service']);
        $this->put(route('admin.categories.update', $category), ['name' => 'Music', 'listing_types' => ['service']])
            ->assertRedirect(route('admin.categories.index'));
        $this->assertSame(['service'], $category->fresh()->listing_types);
        $this->get(route('admin.categories.index'))->assertOk()->assertSee('Listing types')->assertSee('Services');
        $this->getJson(route('api.v1.categories.index'))->assertOk()->assertJsonPath('data.0.listing_types', ['service']);
    }

    #[DataProvider('invalidTypes')]
    public function test_invalid_type_selections_do_not_create_or_change_categories(mixed $types): void
    {
        $this->signInAdmin();
        $category = Category::factory()->create(['name' => 'Music', 'listing_types' => ['event', 'service']]);
        $this->post(route('admin.categories.store'), ['name' => 'New category', 'listing_types' => $types])->assertSessionHasErrors();
        $this->put(route('admin.categories.update', $category), ['name' => 'Changed', 'listing_types' => $types])->assertSessionHasErrors();
        $this->assertDatabaseCount('categories', 1);
        $this->assertSame('Music', $category->fresh()->name);
        $this->assertSame(['event', 'service'], $category->fresh()->listing_types);
        $this->get(route('admin.categories.edit', $category))->assertOk();
    }

    /** @return array<string, array{mixed}> */
    public static function invalidTypes(): array
    {
        return [
            'missing' => [null], 'empty' => [[]], 'scalar' => ['product'],
            'unknown' => [['booking']], 'duplicate' => [['event', 'event']],
            'associative' => [['first' => 'event']], 'nested' => [[['event']]],
        ];
    }

    public function test_validation_keeps_checked_types_when_the_name_needs_correction(): void
    {
        $this->signInAdmin();
        $this->from(route('admin.categories.create'))->post(route('admin.categories.store'), [
            'name' => 'X', 'listing_types' => ['product', 'service'],
        ])->assertSessionHasErrors('name')->assertRedirect(route('admin.categories.create'));
        $this->get(route('admin.categories.create'))->assertOk()
            ->assertSee('value="product" checked', false)->assertSee('value="service" checked', false)
            ->assertDontSee('value="event" checked', false);
    }

    public function test_villager_submissions_require_a_category_that_supports_their_type(): void
    {
        $this->freezeTime();
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->withToken(app(VillagerSession::class)->issue($owner->phone));
        $music = Category::factory()->create(['listing_types' => ['event', 'service']]);
        $products = Category::factory()->create(['listing_types' => ['product']]);
        $stays = Category::factory()->create(['listing_types' => ['accommodation']]);
        foreach (['event' => $music, 'product' => $products, 'service' => $music, 'accommodation' => $stays] as $type => $allowed) {
            $wrong = $type === 'product' ? $music : $products;
            $this->postJson('/api/v1/villager/listings', $this->details($type, $wrong->id))->assertUnprocessable()
                ->assertJsonValidationErrors('category_id')
                ->assertJsonPath('errors.category_id.0', 'Select a category available for this listing type.');
            $this->postJson('/api/v1/villager/listings', $this->details($type, $allowed->id))->assertCreated()
                ->assertJsonPath('data.type', $type)->assertJsonPath('data.category.id', $allowed->id);
        }
        $this->assertDatabaseCount('listings', 4);
    }

    public function test_changed_category_mapping_keeps_existing_listings_but_requires_valid_choices_for_edits_and_reactivation(): void
    {
        $this->signInAdmin();
        $owner = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $category = Category::factory()->create(['listing_types' => ['product']]);
        $active = Listing::factory()->create(['villager_profile_id' => $owner->id, 'category_id' => $category->id, 'status' => 'approved']);
        $inactive = Listing::factory()->create(['villager_profile_id' => $owner->id, 'category_id' => $category->id, 'status' => 'retired']);
        $this->put(route('admin.categories.update', $category), ['name' => $category->name, 'listing_types' => ['service']])
            ->assertRedirect();
        $this->assertSame('approved', $active->fresh()->status);
        $this->assertSame('retired', $inactive->fresh()->status);
        $this->withToken(app(VillagerSession::class)->issue($owner->phone));
        $invalid = $this->details('product', $category->id, 1);
        $this->putJson('/api/v1/villager/listings/'.$active->id, $invalid)->assertUnprocessable()->assertJsonValidationErrors('category_id');
        $this->postJson('/api/v1/villager/listings/'.$inactive->id.'/reactivate', $invalid)->assertUnprocessable()->assertJsonValidationErrors('category_id');
        $replacement = Category::factory()->create(['listing_types' => ['product']]);
        $valid = $this->details('product', $replacement->id, 1);
        $this->putJson('/api/v1/villager/listings/'.$active->id, $valid)->assertOk()->assertJsonPath('data.status', 'pending');
        $this->postJson('/api/v1/villager/listings/'.$inactive->id.'/reactivate', $valid)->assertOk()->assertJsonPath('data.status', 'pending');
        $this->assertDatabaseCount('listings', 2);
    }

    public function test_migration_assigns_defaults_without_changing_existing_listings_or_losing_their_types(): void
    {
        $music = Category::factory()->create(['name' => 'Music']);
        $custom = Category::factory()->create(['name' => 'Custom category']);
        $retired = Category::factory()->create(['name' => 'Guiding', 'status' => 'retired']);
        $listing = Listing::factory()->create(['category_id' => $music->id, 'type' => 'accommodation', 'price_unit' => 'night']);
        $before = $listing->fresh()->getAttributes();
        $migration = require database_path('migrations/2026_12_04_074206_add_listing_types_to_categories_table.php');
        $migration->down();
        $migration->up();
        $this->assertSame(['event', 'service', 'accommodation'], $music->fresh()->listing_types);
        $this->assertSame(Listing::TYPES, $custom->fresh()->listing_types);
        $this->assertSame(['service'], $retired->fresh()->listing_types);
        $this->assertSame('retired', $retired->fresh()->status);
        $this->assertSame($before, $listing->fresh()->getAttributes());
    }

    /** @return array<string, mixed> */
    private function details(string $type, int $categoryId, int $version = 0): array
    {
        return [
            'type' => $type, 'category_id' => $categoryId, 'title' => 'Village cultural experience',
            'description' => 'Discover local traditions with our village community.',
            'price' => 250, 'price_unit' => Listing::PRICE_UNITS[$type][0],
            'photos' => ['assets/images/craft.jpg'], 'submission_version' => $version,
            ...($type === 'event' ? ['event_date' => now()->addDays(2)->toISOString(), 'event_venue' => 'Village community courtyard'] : []),
        ];
    }
}
