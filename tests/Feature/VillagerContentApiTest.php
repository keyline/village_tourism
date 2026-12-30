<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Airport;
use App\Models\AttractionType;
use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\EventType;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\RailStation;
use App\Models\State;
use App\Models\Taluka;
use App\Models\TourType;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use App\Services\AdminContentPhotos;
use App\Services\AdminToken;
use App\Services\ContentModules;
use App\Services\VillagerSession;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Mockery\MockInterface;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class VillagerContentApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
    }

    /** @return array{VillagerProfile, string, array<string, mixed>} */
    private function submission(string $module): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id, 'state' => 'Odisha', 'district' => 'Koraput']);
        $owner = VillagerProfile::factory()->create(['village_id' => $village->id, 'approval_status' => 'approved']);
        $category = Category::factory()->create(['name' => match ($module) {
            'events' => 'Event', 'accommodations' => 'Accommodation', 'tours', 'offerings' => 'Service', default => 'Product',
        }]);
        $data = ['name' => 'Community experience', 'state_id' => $state->id, 'district_id' => $district->id, 'village_ids' => [$village->id]];
        if (! in_array($module, ['offerings', 'local-businesses'], true)) {
            $data += ['latitude' => 19.1234567, 'longitude' => 82.7654321];
        }
        if ($module !== 'attractions') {
            $data['category_id'] = $category->id;
        }
        if ($module !== 'accommodations') {
            $data['description'] = 'Meet local makers and discover the heritage of our village.';
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $data['short_description'] = 'A community heritage experience';
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $data['types'] = [match ($module) {
                'tours' => 'Craft', 'attractions' => 'Natural Heritage', 'events' => 'Festival'
            }];
        }
        if ($module === 'tours') {
            $data['community_ids'] = [Community::query()->create(['name' => 'Community artisans'])->id];
        }
        if ($module === 'events') {
            $data += ['time_mode' => 'dates', 'from_date' => '2027-01-01', 'to_date' => '2027-01-03', 'email' => 'host@example.test'];
        }
        if ($module === 'accommodations') {
            $data += ['accommodation_type_id' => AccommodationType::query()->create(['name' => 'Homestay'])->id,
                'taluka_id' => Taluka::query()->create(['state_id' => $state->id, 'district_id' => $district->id, 'name' => 'Jeypore'])->id,
                'contact_numbers' => ['9876543210']];
        }
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $data['offering_type_ids'] = [OfferingType::query()->create(['name' => 'Handmade crafts'])->id];
        }
        if ($module === 'offerings') {
            $data += ['location_text' => 'Village community centre', 'link' => 'https://example.test/crafts'];
        }
        if ($module === 'local-businesses') {
            $data += ['contact_person' => 'Sita', 'contact_number' => '9876543210',
                'product_category_ids' => [ProductCategory::query()->create(['name' => 'Handloom'])->id]];
        }

        return [$owner, app(VillagerSession::class)->issue($owner->phone), $data];
    }

    /** @return array<string, array{string, string, int}> */
    public static function descriptionFields(): array
    {
        return [
            'tours short' => ['tours', 'short_description', 180],
            'attractions short' => ['attractions', 'short_description', 180],
            'events short' => ['events', 'short_description', 180],
            'accommodations short' => ['accommodations', 'short_description', 180],
            'offerings short' => ['offerings', 'short_description', 180],
            'local-businesses short' => ['local-businesses', 'short_description', 180],
            'tour long' => ['tours', 'description', 500],
            'attraction long' => ['attractions', 'description', 500],
            'event long' => ['events', 'description', 500],
            'offering long' => ['offerings', 'description', 500],
            'business long' => ['local-businesses', 'description', 500],
        ];
    }

    #[DataProvider('descriptionFields')]
    public function test_app_description_limits_reject_create_and_update_without_changing_content(string $module, string $field, int $limit): void
    {
        [, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $short = $field === 'short_description';
        $boundary = $short ? str_repeat("\u{1F33E}", $limit) : implode(' ', array_fill(0, $limit, 'word'));
        $overflow = $boundary.($short ? 'x' : ' extra');
        $message = $short ? "The short description field must not be greater than {$limit} characters." : 'The '.str_replace('_', ' ', $field)." must not exceed {$limit} words.";
        $table = (new (ContentModules::MODELS[$module]))->getTable();
        $this->withToken($token)->postJson($path, [...$data, $field => $overflow])
            ->assertUnprocessable()->assertJsonValidationErrors([$field => $message]);
        $this->assertDatabaseCount($table, 0);
        $created = $this->withToken($token)->postJson($path, [...$data, $field => $boundary])->assertCreated();
        $id = $created->json('data.id');
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertSame($module === 'local-businesses' && $field === 'description' ? '<p>'.$boundary.'</p>' : $boundary, $record->getAttribute($field));
        $original = $record->getAttributes();
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, $field => $overflow, 'version' => 1])
            ->assertUnprocessable()->assertJsonValidationErrors([$field => $message]);
        $this->assertSame($original, $record->fresh()->getAttributes());
        $options = $this->withToken($token)->getJson($path.'/options')->assertOk()->json('data.fields');
        $definition = collect($options)->firstWhere('name', $field);
        $this->assertSame($short ? null : $limit, $definition['max_words']);
        $this->assertSame($short ? $limit : 10000, $definition['max_length']);
    }

    #[DataProvider('descriptionFields')]
    public function test_admin_description_limits_reject_create_and_update_and_show_counters(string $module, string $field, int $limit): void
    {
        [, , $data] = $this->submission($module);
        $this->admin();
        $short = $field === 'short_description';
        $boundary = $short ? str_repeat("\u{1F33E}", $limit) : implode(' ', array_fill(0, $limit, 'word'));
        $overflow = $boundary.($short ? 'x' : ' extra');
        $message = $short ? "The short description field must not be greater than {$limit} characters." : 'The '.str_replace('_', ' ', $field)." must not exceed {$limit} words.";
        $table = (new (ContentModules::MODELS[$module]))->getTable();
        $this->get(route('admin.'.$module.'.create'))->assertOk()
            ->assertSee(($short ? 'data-max-characters' : 'data-max-words').'="'.$limit.'"', false)
            ->assertSee('0 / '.$limit.($short ? ' characters' : ' words'));
        $this->post(route('admin.'.$module.'.store'), [...$data, $field => ['invalid text']])->assertSessionHasErrors($field);
        $this->get(route('admin.'.$module.'.create'))->assertOk();
        $this->post(route('admin.'.$module.'.store'), [...$data, $field => $overflow])
            ->assertSessionHasErrors([$field => $message]);
        $this->assertDatabaseCount($table, 0);
        $this->post(route('admin.'.$module.'.store'), [...$data, $field => $boundary])->assertSessionHasNoErrors()->assertRedirect();
        $record = ContentModules::MODELS[$module]::firstOrFail();
        $this->assertSame($module === 'local-businesses' && $field === 'description' ? '<p>'.$boundary.'</p>' : $boundary, $record->getAttribute($field));
        $original = $record->getAttributes();
        $this->put(route('admin.'.$module.'.update', $record), [...$data, $field => $overflow, 'version' => 1])
            ->assertSessionHasErrors([$field => $message]);
        $this->assertSame($original, $record->fresh()->getAttributes());
    }

    #[DataProvider('modules')]
    public function test_existing_long_short_descriptions_remain_readable_until_explicitly_shortened(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()->json('data.id');
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $legacy = implode(' ', array_fill(0, 45, 'legacy'));
        $record->update(['short_description' => $legacy]);
        $original = $record->fresh()->getAttributes();

        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.values.short_description', $legacy);
        $this->admin();
        $this->get(route('admin.'.$module.'.edit', $record))->assertOk()->assertSee($legacy)->assertSee('314 / 180 characters');
        $this->put(route('admin.'.$module.'.update', $record), [...$data, 'short_description' => $legacy, 'version' => 1])
            ->assertSessionHasErrors('short_description');
        $this->assertSame($original, $record->fresh()->getAttributes());
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'short_description' => $legacy, 'version' => 1])
            ->assertUnprocessable()->assertJsonValidationErrors('short_description');
        $this->assertSame($original, $record->fresh()->getAttributes());
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'short_description' => 'Meet our village community.', 'version' => 1])
            ->assertOk()->assertJsonPath('data.values.short_description', 'Meet our village community.');
    }

    #[DataProvider('modules')]
    public function test_all_listing_types_round_trip_short_and_formatted_long_descriptions(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $data['short_description'] = 'A short community experience.';
        $data['description'] = '<h2>Village heritage</h2><p>Meet <strong>local makers</strong> and <em>artists</em>.</p><ul><li>Craft walks</li><li>Local food</li></ul><blockquote>Travel slowly.</blockquote><p><a href="https://example.test/visit">Visit us</a></p>';
        $path = '/api/v1/villager/content/'.$module;
        $created = $this->withToken($token)->postJson($path, $data)->assertCreated()
            ->assertJsonPath('data.values.short_description', $data['short_description'])
            ->assertJsonPath('data.values.description', "Village heritage\nMeet local makers and artists.\nCraft walks\nLocal food\nTravel slowly.\nVisit us");
        $id = $created->json('data.id');
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertStringContainsString('<strong>local makers</strong>', $record->description);
        $this->assertSame($record->description, $created->json('data.description_html'));
        $options = collect($this->withToken($token)->getJson($path.'/options')->assertOk()->json('data.fields'));
        $this->assertNull($options->firstWhere('name', 'short_description')['max_words']);
        $this->assertSame(180, $options->firstWhere('name', 'short_description')['max_length']);
        $this->assertSame('textarea', $options->firstWhere('name', 'description')['kind']);
        $this->assertTrue($options->firstWhere('name', 'description')['rich_text']);
        $this->assertSame(500, $options->firstWhere('name', 'description')['max_words']);
        $this->admin();
        $this->get(route('admin.'.$module.'.edit', $record))->assertOk()
            ->assertSee('name="short_description"', false)->assertSee('data-rich-text="true"', false);
        $this->get(route('admin.'.$module.'.show', $record))->assertOk()
            ->assertSee('Short description')->assertSee('<strong>local makers</strong>', false);
        $updated = '<p>Updated <em>village craft</em>.</p><ol><li>First stop</li><li>Second stop</li></ol>';
        $this->put(route('admin.'.$module.'.update', $record), [...$data, 'description' => $updated, 'version' => 1])
            ->assertSessionHasNoErrors()->assertRedirect();
        $this->assertSame($updated, $record->fresh()->description);
        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()
            ->assertJsonPath('data.description_html', $updated)
            ->assertJsonPath('data.values.description', "Updated village craft.\nFirst stop\nSecond stop");
        $original = $record->fresh()->getAttributes();
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'short_description' => implode(' ', array_fill(0, 51, 'word')), 'description' => '<p>'.implode(' ', array_fill(0, 501, 'word')).'</p>', 'version' => 2])
            ->assertUnprocessable()->assertJsonValidationErrors(['short_description', 'description']);
        $this->assertSame($original, $record->fresh()->getAttributes());
    }

    #[DataProvider('modules')]
    public function test_all_formatted_descriptions_strip_unsafe_html_and_public_output_is_safe(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $data['description'] = '<p onclick="bad()">Safe <strong>craft</strong>.</p><script>bad()</script><img src=x onerror="bad()"><p><a href="javascript:bad()">Bad link</a></p>';
        $path = '/api/v1/villager/content/'.$module;
        $created = $this->withToken($token)->postJson($path, $data)->assertCreated();
        $record = ContentModules::MODELS[$module]::findOrFail($created->json('data.id'));
        $this->assertSame('<p>Safe <strong>craft</strong>.</p><p>Bad link</p>', $record->description);
        $this->admin();
        $this->post(route('admin.'.$module.'.approve', $record), ['version' => 1])->assertRedirect();
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()
            ->assertJsonPath('data.description', "Safe craft.\nBad link")
            ->assertJsonPath('data.description_html', '<p>Safe <strong>craft</strong>.</p><p>Bad link</p>');
        $record->forceFill(['description' => '<script>legacyBad()</script><p>Legacy <strong>safe</strong></p>'])->save();
        $this->get(route('admin.'.$module.'.show', $record))->assertOk()
            ->assertSee('<strong>safe</strong>', false)->assertDontSee('legacyBad');
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()
            ->assertJsonPath('data.description_html', '<p>Legacy <strong>safe</strong></p>');
    }

    public function test_event_registration_deadline_is_no_longer_an_editable_field(): void
    {
        [, $token, $data] = $this->submission('events');
        $path = '/api/v1/villager/content/events';
        $this->withToken($token)->postJson($path, [...$data, 'registration_closes_at' => '2027-02-01T12:00'])->assertUnprocessable();
        $created = $this->postJson($path, $data)->assertCreated()->assertJsonMissingPath('data.values.registration_closes_at');
        $id = $created->json('data.id');
        $this->putJson($path.'/'.$id, [...$data, 'version' => 1])->assertOk()->assertJsonMissingPath('data.display_values.registration_closes_at');
    }

    #[DataProvider('modules')]
    public function test_owner_preview_includes_readable_location_and_master_names(string $module): void
    {
        [$owner, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $created = $this->withToken($token)->postJson($path, $data)->assertCreated();
        $id = $created->json('data.id');
        $response = $this->getJson($path.'/'.$id)->assertOk()
            ->assertJsonPath('data.display_values.state_id', 'Odisha')
            ->assertJsonPath('data.display_values.district_id', 'Koraput')
            ->assertJsonPath('data.display_values.village_ids', $owner->village->name);

        if ($module === 'tours') {
            $response->assertJsonPath('data.display_values.community_ids', 'Community artisans');
        }
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            OfferingType::query()->whereKey($data['offering_type_ids'])->update(['status' => 'inactive']);
            $this->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.display_values.offering_type_ids', 'Handmade crafts');
        }
        if ($module === 'local-businesses') {
            $response->assertJsonPath('data.display_values.product_category_ids', 'Handloom');
        }
        if ($module === 'accommodations') {
            $response->assertJsonPath('data.display_values.taluka_id', 'Jeypore')
                ->assertJsonPath('data.display_values.accommodation_type_id', 'Homestay');
        }
    }

    private function admin(): void
    {
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    #[DataProvider('modules')]
    public function test_admin_can_reactivate_and_approve_each_listing_with_history_and_fresh_app_counts(string $module): void
    {
        $this->travelTo(Carbon::parse('2026-12-09 10:30:00', 'UTC'));
        [, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()->json('data.id');
        $route = 'admin.'.$module.'.reactivate';
        $this->post(route($route, $id), ['version' => 1])->assertRedirect(route('admin.login'));
        $this->admin();
        $this->get(route('admin.'.$module.'.show', $id))->assertOk()->assertDontSee('Reactivate');
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertRedirect();
        $this->post(route('admin.'.$module.'.deactivate', $id), ['version' => 2])->assertRedirect();
        $this->get(route('admin.'.$module.'.index', ['status' => 'deactivated']))->assertOk()->assertSee(route('admin.'.$module.'.show', $id));
        $this->get(route('admin.'.$module.'.show', $id))->assertOk()->assertSee('Reactivate')->assertSee(route($route, $id));
        $this->post(route($route, $id), ['version' => 2])->assertConflict();
        $this->post(route($route, $id), ['version' => 3, 'status' => 'approved'])->assertUnprocessable();
        $this->post(route($route, $id), [])->assertSessionHasErrors('version');
        $this->travel(1)->seconds();

        $this->post(route($route, $id), ['version' => 3])->assertRedirect(route('admin.'.$module.'.show', $id))->assertSessionHas('status', match ($module) {
            'local-businesses' => 'Local business', default => ucfirst(rtrim($module, 's'))
        }.' reactivated.');

        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertSame('approved', $record->status);
        $this->assertSame(4, $record->version);
        $this->assertTrue($record->reviewed_at->equalTo(now()));
        $this->assertNull($record->deactivated_by);
        $this->assertNull($record->deactivated_at);
        $this->assertNotNull($record->reviewed_by);
        $foreignKey = ($module === 'local-businesses' ? 'local_business' : rtrim($module, 's')).'_id';
        $reviewTable = ($module === 'local-businesses' ? 'local_business' : rtrim($module, 's')).'_reviews';
        $this->assertDatabaseCount($reviewTable, 3);
        $this->assertDatabaseHas($reviewTable, [$foreignKey => $id, 'version' => 1, 'decision' => 'approved']);
        $this->assertDatabaseHas($reviewTable, [$foreignKey => $id, 'version' => 2, 'decision' => 'deactivated']);
        $this->assertDatabaseHas($reviewTable, [$foreignKey => $id, 'version' => 3, 'decision' => 'approved', 'reviewed_by' => $record->reviewed_by]);
        $this->post(route($route, $id), ['version' => 3])->assertConflict();
        $this->post(route($route, $id), ['version' => 4])->assertConflict();
        $this->assertDatabaseCount($reviewTable, 3);
        $this->get(route('admin.'.$module.'.show', $id))->assertOk()->assertDontSee('Reactivate')->assertSee(route('admin.'.$module.'.edit', $id));
        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.status', 'approved')->assertJsonPath('data.version', 4);
        $module = collect($this->getJson('/api/v1/villager/content/modules')->assertOk()->json('data'))->firstWhere('id', $module);
        $this->assertSame(['approved' => 1], $module['counts']);
    }

    #[DataProvider('modules')]
    public function test_admin_can_edit_deactivated_listings_without_reactivating_or_losing_history(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()->json('data.id');
        $this->admin();
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertRedirect();
        $this->post(route('admin.'.$module.'.deactivate', $id), ['version' => 2])->assertRedirect();
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $reviewedAt = $record->reviewed_at;
        $reviewedBy = $record->reviewed_by;
        $deactivatedAt = $record->deactivated_at;
        $deactivatedBy = $record->deactivated_by;
        $this->get(route('admin.'.$module.'.show', $id))->assertOk()
            ->assertSee(route('admin.'.$module.'.edit', $id))->assertSee('Reactivate')->assertDontSee('Reactivate and approve');
        $this->get(route('admin.'.$module.'.edit', $id))->assertOk()->assertSee('Saving changes keeps this listing deactivated');
        unset($data['category_id']);
        $updated = [...$data, 'name' => 'Updated inactive listing', 'version' => 3];
        $this->put(route('admin.'.$module.'.update', $id), [...$updated, 'version' => 2])->assertConflict();

        $this->put(route('admin.'.$module.'.update', $id), $updated)->assertRedirect(route('admin.'.$module.'.show', $id))->assertSessionHasNoErrors();

        $record->refresh();
        $this->assertSame('Updated inactive listing', $record->name);
        $this->assertSame('deactivated', $record->status);
        $this->assertSame(4, $record->version);
        $this->assertSame($deactivatedBy, $record->deactivated_by);
        $this->assertTrue($record->deactivated_at->equalTo($deactivatedAt));
        $this->assertSame($reviewedBy, $record->reviewed_by);
        $this->assertTrue($record->reviewed_at->equalTo($reviewedAt));
        $reviewTable = ($module === 'local-businesses' ? 'local_business' : rtrim($module, 's')).'_reviews';
        $this->assertDatabaseCount($reviewTable, 2);
        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.status', 'deactivated')->assertJsonPath('data.version', 4)->assertJsonPath('data.name', 'Updated inactive listing');
        $this->post(route('admin.'.$module.'.reactivate', $id), ['version' => 3])->assertConflict();
        $this->post(route('admin.'.$module.'.reactivate', $id), ['version' => 4])->assertRedirect();
        $this->assertSame('approved', $record->fresh()->status);
        $this->assertDatabaseCount($reviewTable, 3);
    }

    #[DataProvider('modules')]
    public function test_admin_reactivation_enforces_active_location_and_approved_active_owner(string $module): void
    {
        [$owner, $token, $data] = $this->submission($module);
        $id = $this->withToken($token)->postJson('/api/v1/villager/content/'.$module, $data)->assertCreated()->json('data.id');
        $this->admin();
        $this->post(route('admin.'.$module.'.deactivate', $id), ['version' => 1])->assertRedirect();
        $route = route('admin.'.$module.'.reactivate', $id);
        $state = State::query()->findOrFail($data['state_id']);
        $state->forceFill(['status' => 'disabled'])->save();
        $this->post($route, ['version' => 2])->assertConflict();
        $state->forceFill(['status' => 'active'])->save();
        $owner->forceFill(['approval_status' => 'pending'])->save();
        $this->post($route, ['version' => 2])->assertConflict();
        $owner->forceFill(['approval_status' => 'approved'])->save();
        $owner->user->forceFill(['is_active' => false])->save();
        $this->post($route, ['version' => 2])->assertConflict();
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertSame('deactivated', $record->status);
        $this->assertSame(2, $record->version);
        $this->assertNull($record->reviewed_at);
        $this->assertNotNull($record->deactivated_at);
        $reviewTable = ($module === 'local-businesses' ? 'local_business' : rtrim($module, 's')).'_reviews';
        $this->assertDatabaseCount($reviewTable, 1);
    }

    private function workflow(string $module): void
    {
        [$owner, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $response = $this->withToken($token)->postJson($path, $data)->assertCreated()
            ->assertJsonPath('data.module', $module)->assertJsonPath('data.status', 'pending')->assertJsonPath('data.version', 1);
        $id = $response->json('data.id');
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertSame($owner->user_id, $record->created_by);
        $this->assertSame([$owner->id], $record->villagers()->pluck('villager_profiles.id')->all());
        $this->withToken($token)->getJson($path)->assertOk()->assertJsonCount(1, 'data');
        $this->admin();
        $this->get(route('admin.'.$module.'.index'))->assertOk()->assertSee('Community experience');
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertRedirect();
        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.status', 'approved')->assertJsonPath('data.version', 2);
        $updated = [...$data, 'name' => 'Updated community experience', 'version' => 2];
        $this->withToken($token)->putJson($path.'/'.$id, $updated)->assertOk()->assertJsonPath('data.status', 'pending')->assertJsonPath('data.version', 3);
        $this->assertNull($record->fresh()->reviewed_by);
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 2])->assertConflict();
        $this->withToken($token)->putJson($path.'/'.$id, $updated)->assertConflict();
        $this->withToken($token)->postJson($path.'/'.$id.'/deactivate', ['version' => 3])->assertOk()->assertJsonPath('data.status', 'deactivated');
        $this->withToken($token)->putJson($path.'/'.$id, [...$updated, 'version' => 4])->assertConflict();
        $this->withToken($token)->postJson($path.'/'.$id.'/reactivate', [...$updated, 'version' => 4])->assertOk()
            ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.version', 5);
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 5])->assertRedirect();
        $this->post(route('admin.'.$module.'.deapprove', $id), ['version' => 6])->assertRedirect();
        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.status', 'deapproved');
        $this->withToken($token)->putJson($path.'/'.$id, [...$updated, 'version' => 7])->assertOk()->assertJsonPath('data.status', 'pending');
        $this->assertDatabaseCount($record->getTable(), 1);
        $reviewTable = match ($module) {
            'local-businesses' => 'local_business_reviews', default => rtrim($module, 's').'_reviews'
        };
        $this->assertDatabaseCount($reviewTable, 3);
    }

    public function test_tours_submission_approval_edit_and_reactivation(): void
    {
        $this->workflow('tours');
    }

    public function test_attractions_submission_approval_edit_and_reactivation(): void
    {
        $this->workflow('attractions');
    }

    public function test_events_submission_approval_edit_and_reactivation(): void
    {
        $this->workflow('events');
    }

    public function test_accommodations_submission_approval_edit_and_reactivation(): void
    {
        $this->workflow('accommodations');
    }

    public function test_offerings_submission_approval_edit_and_reactivation(): void
    {
        $this->workflow('offerings');
    }

    public function test_local_businesses_submission_approval_edit_and_reactivation(): void
    {
        $this->workflow('local-businesses');
    }

    #[DataProvider('modules')]
    public function test_dynamic_options_and_counts_are_scoped_and_inactive_choices_are_hidden(string $module): void
    {
        [$owner, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $emptyModules = $this->withToken($token)->getJson('/api/v1/villager/content/modules')->assertOk();
        $this->assertInstanceOf(\stdClass::class, json_decode($emptyModules->getContent())->data[0]->counts);
        $response = $this->withToken($token)->getJson($path.'/options')->assertOk()
            ->assertJsonPath('data.module', $module)->assertJsonPath('data.village_required', $module !== 'accommodations');
        $fields = collect($response->json('data.fields'))->keyBy('name');
        $this->assertArrayHasKey('name', $fields);
        $this->assertArrayNotHasKey('category_id', $fields);
        if ($module === 'accommodations') {
            $this->assertSame('Taluka/Block', $fields['taluka_id']['label']);
        }
        $response->assertJsonMissingPath('data.defaults.category_id');
        $this->assertArrayNotHasKey('villager_ids', $fields);
        $this->assertArrayNotHasKey('created_by', $fields);
        $this->assertArrayNotHasKey('price', $fields);
        $this->withToken($token)->postJson($path, $data)->assertCreated();
        $modules = $this->withToken($token)->getJson('/api/v1/villager/content/modules')->assertOk()->assertJsonCount(6, 'data')->json('data');
        $this->assertSame(1, collect($modules)->firstWhere('id', $module)['counts']['pending']);
        if (isset($data['category_id'])) {
            Category::findOrFail($data['category_id'])->forceFill(['status' => 'retired'])->save();
            $options = $this->withToken($token)->getJson($path.'/options')->assertOk()->json('data.fields');
            $this->assertNull(collect($options)->firstWhere('name', 'category_id'));
            $this->withToken($token)->postJson($path, $data)->assertUnprocessable()->assertJsonValidationErrors('category_id');
        }
    }

    public function test_events_validate_date_and_month_schedules_without_persisting_invalid_content(): void
    {
        [, $token, $data] = $this->submission('events');
        $this->withToken($token)->postJson('/api/v1/villager/content/events', [...$data, 'to_date' => '2026-01-01'])->assertUnprocessable()->assertJsonValidationErrors('to_date');
        unset($data['from_date'], $data['to_date']);
        $data += ['from_month' => 1, 'to_month' => 12];
        $data['time_mode'] = 'months';
        $this->withToken($token)->postJson('/api/v1/villager/content/events', [...$data, 'from_month' => 0])->assertUnprocessable()->assertJsonValidationErrors('from_month');
        $this->withToken($token)->postJson('/api/v1/villager/content/events', $data)->assertCreated()
            ->assertJsonPath('data.values.from_date', null)->assertJsonPath('data.values.from_month', 1);
        $this->assertDatabaseCount('events', 1);
    }

    public function test_approved_accounts_without_a_profile_village_can_choose_locations_on_the_listing(): void
    {
        [$owner, $token, $data] = $this->submission('tours');
        $owner->forceFill(['state_id' => null, 'district_id' => null, 'village_id' => null])->save();
        $this->withToken($token)->postJson('/api/v1/villager/content/tours', $data)->assertCreated()->assertJsonPath('data.values.village_ids', $data['village_ids']);
    }

    public function test_accommodation_can_be_submitted_with_a_taluka_and_no_villages(): void
    {
        [, $token, $data] = $this->submission('accommodations');
        unset($data['village_ids']);
        $this->withToken($token)->postJson('/api/v1/villager/content/accommodations', $data)->assertCreated()
            ->assertJsonPath('data.values.village_ids', [])->assertJsonPath('data.values.taluka_id', $data['taluka_id'])
            ->assertJsonPath('data.values.contact_numbers', ['9876543210']);
    }

    public function test_invalid_uploads_and_empty_sanitized_business_descriptions_leave_no_records_or_files(): void
    {
        Storage::fake('local');
        [, $token, $data] = $this->submission('local-businesses');
        $this->withToken($token)->postJson('/api/v1/villager/content/local-businesses', [...$data, 'description' => '<script>alert(1)</script>'])->assertUnprocessable()->assertJsonValidationErrors('description');
        $this->withToken($token)->withHeader('Accept', 'application/json')->post('/api/v1/villager/content/local-businesses', [
            'details' => json_encode($data), 'photos' => [['file' => UploadedFile::fake()->create('script.jpg', 1, 'image/jpeg')]],
        ])->assertUnprocessable();
        $this->assertDatabaseCount('local_businesses', 0);
        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    public static function modulesWithoutCategorySelector(): array
    {
        return ['tours' => ['tours'], 'events' => ['events'], 'offerings' => ['offerings'], 'local-businesses' => ['local-businesses'], 'accommodations' => ['accommodations']];
    }

    #[DataProvider('modulesWithoutCategorySelector')]
    public function test_category_is_not_exposed_in_forms_lists_details_or_api(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $expected = $data['category_id'];
        unset($data['category_id']);
        $path = '/api/v1/villager/content/'.$module;
        $created = $this->withToken($token)->postJson($path, $data)->assertCreated()->assertJsonMissingPath('data.values.category_id');
        $record = ContentModules::MODELS[$module]::findOrFail($created->json('data.id'));
        $this->assertSame($expected, $record->category_id);
        $other = Category::factory()->create(['name' => $module === 'local-businesses' ? 'Service' : 'Product']);
        $this->postJson($path, [...$data, 'category_id' => $other->id])->assertCreated()->assertJsonMissingPath('data.values.category_id');
        $this->putJson($path.'/'.$record->id, [...$data, 'version' => 1, 'category_id' => $other->id])->assertOk()->assertJsonMissingPath('data.values.category_id');
        $this->assertSame($expected, $record->fresh()->category_id);
        $record->forceFill(['category_id' => $other->id])->save();
        $this->putJson($path.'/'.$record->id, [...$data, 'version' => 2])->assertOk()->assertJsonMissingPath('data.values.category_id');
        $this->admin();
        $this->get(route('admin.'.$module.'.create'))->assertOk()->assertDontSee('Listing category type')->assertDontSee('name="category_id"', false);
        $this->get(route('admin.'.$module.'.edit', $record->id))->assertOk()->assertDontSee('Listing category type')->assertDontSee('name="category_id"', false);
        $this->get(route('admin.'.$module.'.index'))->assertOk()->assertDontSee('Listing category');
        $this->get(route('admin.'.$module.'.show', $record->id))->assertOk()->assertDontSee('Listing category');
        $this->assertSame($other->id, $record->fresh()->category_id);
        $this->post(route('admin.'.$module.'.store'), $data)->assertSessionHasNoErrors()->assertRedirect();
        $adminRecord = ContentModules::MODELS[$module]::query()->latest('id')->firstOrFail();
        $this->assertSame($expected, $adminRecord->category_id);
        $adminRecord->forceFill(['category_id' => $other->id])->save();
        $this->put(route('admin.'.$module.'.update', $adminRecord), [...$data, 'version' => $adminRecord->version])->assertSessionHasNoErrors()->assertRedirect();
        $this->assertSame($other->id, $adminRecord->fresh()->category_id);
    }

    public static function typeMasters(): array
    {
        return ['tours' => ['tours', TourType::class], 'attractions' => ['attractions', AttractionType::class], 'events' => ['events', EventType::class]];
    }

    #[DataProvider('typeMasters')]
    public function test_custom_master_types_are_available_and_disabled_types_block_submission_and_approval(string $module, string $model): void
    {
        [, $token, $data] = $this->submission($module);
        $type = $model::factory()->create(['name' => 'Community Heritage']);
        $model::factory()->create(['name' => 'Unavailable Heritage', 'status' => 'inactive']);
        $path = '/api/v1/villager/content/'.$module;
        $options = $this->withToken($token)->getJson($path.'/options')->assertOk();
        $types = collect($options->json('data.fields'))->firstWhere('name', 'types')['options'];
        $this->assertContains(['value' => 'Community Heritage', 'label' => 'Community Heritage'], $types);
        $this->assertNotContains(['value' => 'Unavailable Heritage', 'label' => 'Unavailable Heritage'], $types);
        $data['types'] = ['Community Heritage'];
        $id = $this->postJson($path, $data)->assertCreated()->assertJsonPath('data.values.types', ['Community Heritage'])->json('data.id');
        $type->forceFill(['status' => 'inactive'])->save();
        $this->postJson($path, $data)->assertUnprocessable()->assertJsonValidationErrors('types.0');
        $this->admin();
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertConflict();
        $this->assertSame('pending', ContentModules::MODELS[$module]::findOrFail($id)->status);
    }

    public static function multipleOfferingModules(): array
    {
        return ['offerings' => ['offerings'], 'local-businesses' => ['local-businesses']];
    }

    #[DataProvider('multipleOfferingModules')]
    public function test_multiple_offering_types_round_trip_and_disabled_choices_do_not_change_saved_types(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $second = OfferingType::query()->create(['name' => 'Community guiding']);
        $data['offering_type_ids'][] = $second->id;
        $path = '/api/v1/villager/content/'.$module;
        $options = $this->withToken($token)->getJson($path.'/options')->assertOk();
        $field = collect($options->json('data.fields'))->firstWhere('name', 'offering_type_ids');
        $this->assertSame('multi', $field['kind']);
        $id = $this->postJson($path, $data)->assertCreated()->assertJsonPath('data.values.offering_type_ids', $data['offering_type_ids'])->json('data.id');
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertSame(2, $record->offeringTypes()->count());
        $this->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.values.offering_type_ids', $data['offering_type_ids'])->assertJsonMissingPath('data.values.offering_type_id');
        $second->forceFill(['status' => 'inactive'])->save();
        $this->putJson($path.'/'.$id, [...$data, 'version' => 1])->assertUnprocessable()->assertJsonValidationErrors('offering_type_ids.1');
        $this->assertSame(2, $record->offeringTypes()->count());
        $this->assertSame(1, $record->fresh()->version);
        $data['offering_type_ids'] = [$data['offering_type_ids'][0]];
        $this->putJson($path.'/'.$id, [...$data, 'version' => 1])->assertOk()->assertJsonPath('data.values.offering_type_ids', $data['offering_type_ids']);
        $this->assertSame(1, $record->offeringTypes()->count());
    }

    /** @return array<string, array{string}> */
    public static function modules(): array
    {
        return array_combine(array_keys(ContentModules::MODELS), array_map(fn (string $module): array => [$module], array_keys(ContentModules::MODELS)));
    }

    #[DataProvider('modules')]
    public function test_unverified_unapproved_and_other_villagers_cannot_access_submissions(string $module): void
    {
        $path = '/api/v1/villager/content/'.$module;
        $this->getJson($path)->assertUnauthorized();
        [$owner, $token, $data] = $this->submission($module);
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()->json('data.id');
        $other = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $otherToken = app(VillagerSession::class)->issue($other->phone);
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $record->villagers()->attach($other->id);
        $this->withToken($otherToken)->getJson($path)->assertOk()->assertJsonCount(0, 'data');
        $this->withToken($otherToken)->getJson($path.'/'.$id)->assertNotFound();
        $this->withToken($otherToken)->putJson($path.'/'.$id, [...$data, 'version' => 1])->assertNotFound();
        $this->withToken($otherToken)->postJson($path.'/'.$id.'/deactivate', ['version' => 1])->assertNotFound();
        $this->withToken($otherToken)->postJson($path.'/'.$id.'/reactivate', [...$data, 'version' => 1])->assertNotFound();
        $owner->forceFill(['approval_status' => 'pending'])->save();
        $this->withToken($token)->getJson($path)->assertForbidden();
        $this->withToken($token)->postJson($path, $data)->assertForbidden();
        $this->admin();
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertConflict();
        $owner->forceFill(['approval_status' => 'approved'])->save();
        $owner->user->forceFill(['is_active' => false])->save();
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertConflict();
        $owner->user->forceFill(['is_active' => true])->save();
        $owner->delete();
        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertConflict();
        $this->assertSame('pending', $record->fresh()->status);
    }

    #[DataProvider('modules')]
    public function test_validation_rejects_forged_fields_and_inactive_or_mismatched_locations(string $module): void
    {
        [$owner, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        foreach (['status' => 'approved', 'created_by' => $owner->user_id, 'villager_ids' => [$owner->id], 'unexpected' => 'value', 'new_community_name' => 'Forged community', 'new_tour_type_name' => 'Forged type', 'new_attraction_type_name' => 'Forged type', 'new_event_type_name' => 'Forged type', 'new_offering_type_name' => 'Forged type', 'new_product_category_name' => 'Forged category'] as $field => $value) {
            $this->withToken($token)->postJson($path, [...$data, $field => $value])->assertUnprocessable();
        }
        $this->withToken($token)->postJson($path, [...$data, 'name' => ''])->assertUnprocessable()->assertJsonValidationErrors('name');
        $this->withToken($token)->postJson($path, [...$data, 'district_id' => 99999])->assertUnprocessable()->assertJsonValidationErrors('district_id');
        $this->withToken($token)->postJson($path, [...$data, 'youtube_video_urls' => ['https://example.test/not-youtube']])->assertUnprocessable()->assertJsonValidationErrors('youtube_video_urls.0');
        $owner->village->forceFill(['status' => 'retired'])->save();
        $this->withToken($token)->postJson($path, $data)->assertUnprocessable()->assertJsonValidationErrors('village_ids.0');
        $this->assertDatabaseCount((new (ContentModules::MODELS[$module]))->getTable(), 0);
    }

    #[DataProvider('modules')]
    public function test_photos_upload_privately_and_foreign_photo_ids_are_rejected(string $module): void
    {
        Storage::fake('local');
        [$owner, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $this->withToken($token)->withHeader('Accept', 'application/json');
        $response = $this->post($path, ['details' => json_encode($data), 'photos' => [['file' => UploadedFile::fake()->image('craft.png'), 'description' => 'Local craft']]])->assertCreated()->assertJsonCount(1, 'data.photos');
        $id = $response->json('data.id');
        $photo = $response->json('data.photos.0.id');
        $this->get($path.'/'.$id.'/photos/'.$photo)->assertOk()->assertHeader('Content-Type', 'image/jpeg')->assertHeader('X-Content-Type-Options', 'nosniff');
        $other = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $otherToken = app(VillagerSession::class)->issue($other->phone);
        $this->withToken($otherToken)->get($path.'/'.$id.'/photos/'.$photo)->assertNotFound();
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'version' => 1, 'remove_photo_ids' => [99999]])->assertUnprocessable();
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'version' => 1, 'remove_photo_ids' => [$photo]])->assertOk()->assertJsonCount(0, 'data.photos');
        $this->assertSame([], Storage::disk('local')->allFiles());
    }

    #[DataProvider('modules')]
    public function test_pending_review_badges_update_on_page_load_after_review_and_resubmission(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()->json('data.id');
        $this->admin();
        $page = $this->get(route('admin.'.$module.'.index'))->assertOk()
            ->assertSee('data-pending-count="'.$module.'"', false)
            ->assertSee('data-pending-count="listings"', false)
            ->assertSee('Refresh the page to update counts.')
            ->assertSee(route('admin.'.$module.'.index', ['status' => 'pending']));
        $this->assertSame(2, substr_count($page->getContent(), 'data-pending-count="'.$module.'"'));

        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertRedirect();
        $this->get(route('admin.'.$module.'.index'))->assertOk()->assertDontSee('data-pending-count="'.$module.'"', false);

        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'version' => 2])->assertOk();
        $this->get(route('admin.'.$module.'.index'))->assertOk()->assertSee('data-pending-count="'.$module.'"', false);
    }

    #[DataProvider('modules')]
    public function test_dashboard_includes_each_listing_queue_and_updates_after_approval(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $id = $this->withToken($token)->postJson('/api/v1/villager/content/'.$module, $data)->assertCreated()->json('data.id');
        $this->admin();
        foreach (['home', 'admin.dashboard'] as $name) {
            $this->get(route($name))->assertOk()->assertViewHas('pendingListingCount', 1)
                ->assertViewHas('pendingReviewCount', 1)->assertViewHas('pendingListingCounts.'.$module, 1)
                ->assertSee(route('admin.'.$module.'.index', ['status' => 'pending']))
                ->assertSee(route('admin.pending-listings.index'))->assertSee('data-pending-reviews', false)->assertDontSee('Upcoming')->assertDontSee('Awaiting listings module');
        }

        $this->get(route('admin.pending-listings.index'))->assertOk()
            ->assertViewHas('listings', fn ($listings): bool => $listings->total() === 1 && $listings->first()->module === $module)
            ->assertSee(route('admin.'.$module.'.show', $id));

        $this->post(route('admin.'.$module.'.approve', $id), ['version' => 1])->assertRedirect();
        $this->get(route('admin.pending-listings.index'))->assertOk()->assertSee('No pending listings match these filters.');
        foreach (['home', 'admin.dashboard'] as $name) {
            $this->get(route($name))->assertOk()->assertViewHas('pendingListingCount', 0)
                ->assertViewHas('pendingReviewCount', 0)->assertSee('No listings awaiting review');
        }
    }

    public function test_combined_pending_listings_can_be_searched_filtered_and_paginated(): void
    {
        [, $tourToken, $tourData] = $this->submission('tours');
        $tourId = $this->withToken($tourToken)->postJson('/api/v1/villager/content/tours', [...$tourData, 'name' => 'Village walking tour'])->assertCreated()->json('data.id');
        [, $eventToken, $eventData] = $this->submission('events');
        $this->withToken($eventToken)->postJson('/api/v1/villager/content/events', [...$eventData, 'name' => 'Harvest festival'])->assertCreated();
        $this->admin();
        $route = 'admin.pending-listings.index';
        $tour = ContentModules::MODELS['tours']::findOrFail($tourId);
        $tour->replicate()->forceFill(['name' => 'Already reviewed', 'status' => 'approved'])->save();
        $this->get(route($route))->assertOk()->assertViewHas('listings', fn ($listings): bool => $listings->total() === 2)
            ->assertSee('Village walking tour')->assertSee('Harvest festival')->assertDontSee('Already reviewed');
        $this->get(route($route, ['search' => 'walking']))->assertOk()->assertSee('Village walking tour')->assertDontSee('Harvest festival');
        $this->get(route($route, ['type' => 'events']))->assertOk()->assertSee('Harvest festival')->assertDontSee('Village walking tour');
        $this->get(route($route, ['type' => 'events', 'search' => 'walking']))->assertOk()->assertSee('No pending listings match these filters.');
        $this->get(route($route, ['type' => 'invalid']), ['Accept' => 'application/json'])->assertUnprocessable();

        for ($index = 1; $index <= 15; $index++) {
            $tour->replicate()->forceFill(['name' => 'Another walking tour '.$index])->save();
        }
        $this->get(route($route, ['type' => 'tours']))->assertOk()
            ->assertViewHas('listings', fn ($listings): bool => $listings->total() === 16 && $listings->count() === 15)
            ->assertSee('type=tours&amp;page=2', false);
        $this->get(route($route, ['type' => 'tours', 'page' => 2]))->assertOk()
            ->assertViewHas('listings', fn ($listings): bool => $listings->count() === 1)->assertDontSee('Harvest festival');
    }

    #[DataProvider('modules')]
    public function test_web_listing_photos_and_timestamps_show_in_details_and_directory(string $module): void
    {
        Storage::fake('local');
        $this->travelTo(Carbon::parse('2026-12-08 01:15:00', 'UTC'));
        [, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->post($path, [
            'details' => json_encode($data),
            'photos' => [['file' => UploadedFile::fake()->image('craft.png'), 'description' => '<script>alert("photo")</script>']],
        ])->assertCreated()->json('data.id');
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $photo = $record->photos()->firstOrFail();
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        $this->get(route('admin.'.$module.'.show', $record))->assertOk()
            ->assertSee('Photos (1)')
            ->assertSee('src="'.route('admin.'.$module.'.photos.show', [$record, $photo, 'thumbnail']).'"', false)
            ->assertSee('href="'.route('admin.'.$module.'.photos.show', [$record, $photo, 'original']).'"', false)
            ->assertSee('<script>alert("photo")</script>')
            ->assertDontSee('<script>alert("photo")</script>', false)
            ->assertSee('08 Dec 2026, 06:45 AM IST')->assertSee('Not currently approved');
        $this->get(route('admin.'.$module.'.photos.show', [$record, $photo, 'thumbnail']))->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->get(route('admin.'.$module.'.photos.show', [$record, $photo, 'original']))->assertOk()->assertHeader('Content-Type', 'image/png');

        $this->travelTo(Carbon::parse('2026-12-08 02:20:00', 'UTC'));
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'version' => 1])->assertOk();
        foreach (['index' => [], 'show' => $record] as $page => $parameters) {
            $this->get(route('admin.'.$module.'.'.$page, $parameters))->assertOk()
                ->assertSeeInOrder(['Created', '08 Dec 2026, 06:45 AM IST', 'Last updated', '08 Dec 2026, 07:50 AM IST', 'Approved', 'Not currently approved']);
        }

        $this->travelTo(Carbon::parse('2026-12-08 03:25:00', 'UTC'));
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
        $this->post(route('admin.'.$module.'.approve', $record), ['version' => 2])->assertRedirect();
        foreach (['index' => [], 'show' => $record] as $page => $parameters) {
            $this->get(route('admin.'.$module.'.'.$page, $parameters))->assertOk()
                ->assertSeeInOrder(['Created', '08 Dec 2026, 06:45 AM IST', 'Last updated', '08 Dec 2026, 08:55 AM IST', 'Approved', '08 Dec 2026, 08:55 AM IST'])
                ->assertDontSee('Not currently approved');
        }
    }

    #[DataProvider('modules')]
    public function test_multiple_youtube_videos_are_saved_previewed_and_removed_in_web_and_api(string $module): void
    {
        [$owner, $token, $data] = $this->submission($module);
        $urls = ['https://youtu.be/dQw4w9WgXcQ', 'https://www.youtube.com/shorts/aqz-KE-bpKQ'];
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, [...$data, 'youtube_video_urls' => $urls])
            ->assertCreated()->assertJsonPath('data.values.youtube_video_urls', $urls)->json('data.id');
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertSame($urls, $record->youtube_video_urls);
        $this->admin();
        $this->get(route('admin.'.$module.'.edit', $id))->assertOk()->assertSee('data-youtube-editor', false)->assertSee($urls[0]);
        $this->get(route('admin.'.$module.'.show', $id))->assertOk()
            ->assertSee('https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg', false)
            ->assertSee('https://www.youtube.com/watch?v=aqz-KE-bpKQ', false);
        $this->put(route('admin.'.$module.'.update', $id), [...$data, 'youtube_video_urls' => [$urls[1]], 'version' => 1])->assertSessionHasNoErrors()->assertRedirect();
        $this->assertSame([$urls[1]], $record->fresh()->youtube_video_urls);
        $this->withToken($token)->getJson($path.'/'.$id)->assertOk()->assertJsonPath('data.values.youtube_video_urls', [$urls[1]]);
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'youtube_video_urls' => [], 'version' => 2])
            ->assertOk()->assertJsonPath('data.values.youtube_video_urls', []);
        $this->assertSame([], $record->fresh()->youtube_video_urls);
        $this->get(route('admin.'.$module.'.show', $id))->assertOk()->assertDontSee('hqdefault.jpg');
        $this->post(route('admin.'.$module.'.store'), [...$data, 'youtube_video_urls' => $urls])->assertSessionHasNoErrors()->assertRedirect();
        $created = ContentModules::MODELS[$module]::latest('id')->firstOrFail();
        $this->assertSame($urls, $created->youtube_video_urls);
        $this->put(route('admin.'.$module.'.update', $created), [...$data, 'youtube_video_urls' => '', 'version' => $created->version])->assertSessionHasNoErrors()->assertRedirect();
        $this->assertEmpty($created->fresh()->youtube_video_urls);
    }

    #[DataProvider('modules')]
    public function test_video_lists_reject_invalid_values_with_422_without_saving(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $url = 'https://youtu.be/dQw4w9WgXcQ';
        $invalid = [
            [$url, 'youtube_video_urls'],
            [['video' => $url], 'youtube_video_urls'],
            [[null], 'youtube_video_urls.0'],
            [[['url' => $url]], 'youtube_video_urls.0'],
            [[$url, $url], 'youtube_video_urls.0'],
            [['javascript:alert(1)'], 'youtube_video_urls.0'],
            [['https://youtube.com.evil.test/watch?v=dQw4w9WgXcQ'], 'youtube_video_urls.0'],
            [[...array_fill(0, 6, $url)], 'youtube_video_urls'],
        ];
        foreach ($invalid as [$videos, $field]) {
            $this->withToken($token)->postJson('/api/v1/villager/content/'.$module, [...$data, 'youtube_video_urls' => $videos])
                ->assertUnprocessable()->assertJsonValidationErrors($field);
        }
        $this->assertDatabaseCount((new (ContentModules::MODELS[$module]))->getTable(), 0);
        $fiveVideos = array_map(fn (int $index): string => 'https://youtu.be/AAAAAAAAAA'.$index, range(1, 5));
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, [...$data, 'youtube_video_urls' => $fiveVideos])
            ->assertCreated()->assertJsonPath('data.values.youtube_video_urls', $fiveVideos)->json('data.id');
        $sixVideos = [...$fiveVideos, 'https://youtu.be/AAAAAAAAAA6'];
        $this->withToken($token)->putJson($path.'/'.$id, [...$data, 'youtube_video_urls' => $sixVideos, 'version' => 1])
            ->assertUnprocessable()->assertJsonValidationErrors('youtube_video_urls');
        $this->assertSame($fiveVideos, ContentModules::MODELS[$module]::findOrFail($id)->youtube_video_urls);
        $this->admin();
        $this->post(route('admin.'.$module.'.store'), [...$data, 'youtube_video_urls' => $sixVideos])
            ->assertSessionHasErrors('youtube_video_urls');
    }

    #[DataProvider('modules')]
    public function test_existing_single_youtube_link_is_preserved_when_migrating_to_multiple_links(string $module): void
    {
        [, $token, $data] = $this->submission($module);
        $id = $this->withToken($token)->postJson('/api/v1/villager/content/'.$module, $data)->assertCreated()->json('data.id');
        $table = (new (ContentModules::MODELS[$module]))->getTable();
        DB::table($table)->where('id', $id)->update(['youtube_video_url' => 'https://youtu.be/dQw4w9WgXcQ']);
        $migration = require database_path('migrations/2026_12_07_152101_add_youtube_video_urls_to_content_tables.php');
        $migration->down();
        $migration->up();
        $record = ContentModules::MODELS[$module]::findOrFail($id);
        $this->assertSame(['https://youtu.be/dQw4w9WgXcQ'], $record->youtube_video_urls);
        $this->assertDatabaseCount($table, 1);
    }

    #[DataProvider('modules')]
    public function test_admin_creates_each_listing_as_approved_with_review_history_and_public_access(string $module): void
    {
        [, , $data] = $this->submission($module);
        $this->admin();
        $admin = User::query()->where('role', 'super_admin')->firstOrFail();
        $this->get(route('admin.'.$module.'.create'))->assertOk()
            ->assertSee('Listings created by Admin are approved immediately.')->assertDontSee('Approval is a separate review step.');
        $this->post(route('admin.'.$module.'.store'), $data)->assertRedirect()->assertSessionHasNoErrors();
        $record = ContentModules::MODELS[$module]::query()->latest('id')->firstOrFail();
        $this->assertSame('approved', $record->status);
        $this->assertSame($admin->id, $record->created_by);
        $this->assertSame($admin->id, $record->reviewed_by);
        $this->assertNotNull($record->reviewed_at);
        $this->assertSame(2, $record->version);
        $name = Str::snake(class_basename($record));
        $this->assertDatabaseHas($name.'_reviews', [
            $name.'_id' => $record->id, 'decision' => 'approved',
            'reviewed_by' => $admin->id, 'version' => 1,
        ]);
        $this->get(route('admin.'.$module.'.show', $record))->assertOk()
            ->assertDontSee('action="'.route('admin.'.$module.'.approve', $record).'"', false);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()->assertJsonPath('data.id', $record->id);
        $this->post(route('admin.'.$module.'.approve', $record), ['version' => $record->version])->assertConflict();
        $this->assertDatabaseCount($name.'_reviews', 1);
    }

    #[DataProvider('modules')]
    public function test_admin_creation_rolls_back_when_publication_becomes_unavailable(string $module): void
    {
        [, , $data] = $this->submission($module);
        $this->admin();
        $admin = User::query()->where('role', 'super_admin')->firstOrFail();
        $this->partialMock(AdminContentPhotos::class, function (MockInterface $mock): void {
            $mock->shouldReceive('save')->once()->andReturnUsing(function (Model $record, array $photos): void {
                User::query()->whereKey($record->created_by)->update(['is_active' => false]);
            });
        });
        $this->post(route('admin.'.$module.'.store'), $data)->assertConflict();
        $model = new (ContentModules::MODELS[$module]);
        $this->assertDatabaseCount($model->getTable(), 0);
        $this->assertDatabaseCount(Str::snake(class_basename($model)).'_reviews', 0);
        $this->assertTrue($admin->fresh()->is_active);
    }

    #[DataProvider('modules')]
    public function test_private_owner_details_use_the_tourist_content_format_without_public_photos_or_visibility(string $module): void
    {
        [$owner, $token, $data] = $this->submission($module);
        $path = '/api/v1/villager/content/'.$module;
        $id = $this->withToken($token)->postJson($path, $data)->assertCreated()->json('data.id');
        $owner->village->forceFill(['latitude' => '19.0456800', 'longitude' => '82.9212460'])->save();
        $airport = Airport::query()->create(['name' => 'Local Airport']);
        $station = RailStation::query()->create(['name' => 'Local Station']);
        $inactive = Airport::query()->create(['name' => 'Hidden Airport']);
        $inactive->forceFill(['status' => 'inactive'])->save();
        $owner->village->airports()->attach([$airport->id, $inactive->id]);
        $owner->village->railStations()->attach($station->id);
        $response = $this->getJson($path.'/'.$id)->assertOk()
            ->assertJsonPath('data.status', 'pending')->assertJsonPath('data.preview.module', $module)
            ->assertJsonPath('data.preview.name', $data['name'])->assertJsonPath('data.preview.photos', [])
            ->assertJsonPath('data.preview.can_enquire', false)->assertJsonPath('data.preview.villages.0.latitude', 19.04568)
            ->assertJsonPath('data.preview.villages.0.airports', ['Local Airport'])
            ->assertJsonPath('data.preview.villages.0.rail_stations', ['Local Station']);
        if ($module === 'events') {
            $this->assertNotEmpty($response->json('data.preview.details.When'));
            $response->assertJsonMissingPath('data.preview.details.time_mode')->assertJsonMissingPath('data.preview.details.from_date');
        }
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$id)->assertNotFound();
        $other = VillagerProfile::factory()->create(['approval_status' => 'approved']);
        $this->withToken(app(VillagerSession::class)->issue($other->phone))->getJson($path.'/'.$id)->assertNotFound();
        $this->withToken('invalid')->getJson($path.'/'.$id)->assertUnauthorized();
    }
}
