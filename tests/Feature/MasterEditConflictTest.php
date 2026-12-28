<?php

namespace Tests\Feature;

use App\Models\AccommodationType;
use App\Models\Airport;
use App\Models\AttractionType;
use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\EventType;
use App\Models\Headquarter;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\RailStation;
use App\Models\State;
use App\Models\Taluka;
use App\Models\TourType;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use App\Services\ContentModules;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class MasterEditConflictTest extends TestCase
{
    use RefreshDatabase;

    private function signIn(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));
    }

    /** @return array<string, array{string, class-string<Model>}> */
    public static function masters(): array
    {
        return [
            'tour type' => ['tour-types', TourType::class],
            'attraction type' => ['attraction-types', AttractionType::class],
            'event type' => ['event-types', EventType::class],
            'offering type' => ['offering-types', OfferingType::class],
            'accommodation type' => ['accommodation-types', AccommodationType::class],
            'product category' => ['product-categories', ProductCategory::class],
            'community' => ['communities', Community::class],
            'airport' => ['airports', Airport::class],
            'rail station' => ['rail-stations', RailStation::class],
            'headquarters' => ['headquarters', Headquarter::class],
            'district' => ['districts', District::class],
            'taluka' => ['talukas', Taluka::class],
            'village' => ['villages', Village::class],
        ];
    }

    /** @param class-string<Model> $class
     * @return array{Model, array<string, mixed>}
     */
    private function master(string $class): array
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->create(['state_id' => $state->id, 'name' => 'Conflict district']);
        $data = ['name' => 'Original master'];
        if (in_array($class, [Headquarter::class, District::class, Taluka::class, Village::class], true)) {
            $data['state_id'] = $state->id;
        }
        if (in_array($class, [Taluka::class, Village::class], true)) {
            $data['district_id'] = $district->id;
        }
        if ($class === Village::class) {
            $data['location_type'] = 'Village';
        }
        $record = $class === Village::class
            ? Village::factory()->create([...$data, 'state' => $state->name, 'district' => $district->name])->fresh()
            : $class::query()->create($data)->fresh();

        return [$record, $data];
    }

    #[DataProvider('masters')]
    public function test_stale_master_edits_preserve_input_and_cannot_overwrite_a_newer_save(string $module, string $class): void
    {
        $this->signIn();
        [$record, $data] = $this->master($class);
        $edit = route('admin.'.$module.'.edit', $record);
        $update = route('admin.'.$module.'.update', $record);
        $this->get($edit)->assertOk()->assertSee('name="version" value="1"', false);
        $this->from($edit)->put($update, [...$data, 'name' => 'Latest saved name', 'version' => 1])
            ->assertRedirect(route('admin.'.$module.'.index'));
        $this->assertSame(2, (int) $record->fresh()->version);
        $this->from($edit)->put($update, [...$data, 'name' => 'Unsaved draft', 'version' => 1])
            ->assertRedirect($edit)->assertSessionHasErrors('conflict')
            ->assertSessionHasInput('name', 'Unsaved draft');
        $this->assertSame('Latest saved name', $record->fresh()->name);
        $this->assertSame(2, (int) $record->fresh()->version);
        $this->get($edit)->assertOk()->assertSee('Unsaved draft')->assertSee('name="version" value="2"', false)
            ->assertSee('Your entries have been kept')->assertSee('Latest saved name')
            ->assertSee('View the latest saved values in a new tab');
        $this->get($edit)->assertOk()->assertSee('Latest saved name')->assertDontSee('Unsaved draft');
        $this->withCredentials()->putJson($update, [...$data, 'name' => 'JSON draft', 'version' => 1])->assertConflict();
        $this->assertSame('Latest saved name', $record->fresh()->name);
    }

    public function test_missing_versions_and_invalid_names_do_not_change_a_master(): void
    {
        $this->signIn();
        $record = Community::query()->create(['name' => 'Original community'])->fresh();
        $path = route('admin.communities.update', $record);
        $this->withCredentials()->putJson($path, ['name' => 'Missing version'])->assertUnprocessable()->assertJsonValidationErrors('version');
        $this->withCredentials()->putJson($path, ['name' => '', 'version' => 1])->assertUnprocessable()->assertJsonValidationErrors('name');
        $this->assertSame('Original community', $record->fresh()->name);
        $this->assertSame(1, (int) $record->fresh()->version);
    }

    #[DataProvider('masters')]
    public function test_inactive_edits_have_clear_feedback_and_repeated_status_actions_are_no_ops(string $module, string $class): void
    {
        $this->signIn();
        [$record, $data] = $this->master($class);
        $deactivate = $module === 'villages' ? 'retire' : 'disable';
        $path = route('admin.'.$module.'.'.$deactivate, $record);
        $this->post($path)->assertRedirect();
        $this->assertSame(2, (int) $record->fresh()->version);
        $this->post($path)->assertRedirect()->assertSessionHas('status');
        $this->assertSame(2, (int) $record->fresh()->version);
        $this->get(route('admin.'.$module.'.edit', $record))->assertConflict()->assertSee('Activate it from the list');
        $this->put(route('admin.'.$module.'.update', $record), [...$data, 'name' => 'Retained draft', 'version' => 1])
            ->assertConflict()->assertSee('Retained draft')->assertSee('Your unsaved entries');
        $this->assertSame('Original master', $record->fresh()->name);
        $this->post(route('admin.'.$module.'.enable', $record))->assertRedirect();
        $this->assertSame(3, (int) $record->fresh()->version);
        $this->post(route('admin.'.$module.'.enable', $record))->assertRedirect();
        $this->assertSame(3, (int) $record->fresh()->version);
    }

    /** @return array<string, array{string, string, class-string<Model>}> */
    public static function listingTypes(): array
    {
        return [
            'tour' => ['tours', 'tour-types', TourType::class],
            'attraction' => ['attractions', 'attraction-types', AttractionType::class],
            'event' => ['events', 'event-types', EventType::class],
        ];
    }

    #[DataProvider('listingTypes')]
    public function test_used_type_renames_keep_ids_and_refresh_public_labels_filters_and_search(string $module, string $masterModule, string $typeClass): void
    {
        $this->signIn();
        $type = $typeClass::query()->create(['name' => 'Original classification'])->fresh();
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->create(['state_id' => $state->id, 'name' => 'Public district']);
        $village = Village::factory()->create(['state_id' => $state->id, 'district_id' => $district->id]);
        $class = ContentModules::MODELS[$module];
        $data = ['name' => 'Linked experience', 'short_description' => 'Meet village artisans', 'description' => 'Discover local crafts.',
            'types' => [$type->name], 'status' => 'approved', 'created_by' => User::query()->where('role', 'super_admin')->value('id')];
        if ($module !== 'attractions') {
            $data['category_id'] = Category::factory()->create()->id;
        }
        if ($module === 'events') {
            $data += ['time_mode' => 'dates', 'from_date' => '2027-01-01', 'to_date' => '2027-01-02'];
        }
        $record = $class::query()->forceCreate($data);
        $record->villages()->attach($village->id);
        $this->put(route('admin.'.$masterModule.'.update', $type), ['name' => 'Renamed classification', 'version' => 1])->assertRedirect();
        $this->assertSame([$type->id], $record->fresh()->listingTypes->modelKeys());
        $this->assertSame(['Renamed classification'], $record->fresh()->types);
        $this->getJson('/api/v1/tourist/listings/'.$module.'/'.$record->id)->assertOk()
            ->assertJsonPath('data.types.0', 'Renamed classification');
        $this->getJson('/api/v1/tourist/listings?'.http_build_query(['module' => $module, 'category' => 'Renamed classification']))
            ->assertOk()->assertJsonPath('meta.total', 1);
        $this->getJson('/api/v1/tourist/listings?'.http_build_query(['module' => $module, 'q' => 'Renamed classification']))
            ->assertOk()->assertJsonPath('meta.total', 1);
        $this->getJson('/api/v1/tourist/listings?'.http_build_query(['module' => $module, 'q' => 'Original classification']))
            ->assertOk()->assertJsonPath('meta.total', 0);
    }

    public function test_state_status_changes_are_versioned_and_retries_are_safe(): void
    {
        $this->signIn();
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $this->post(route('admin.states.disable', $state))->assertRedirect();
        $this->post(route('admin.states.disable', $state))->assertRedirect();
        $this->assertSame(2, (int) $state->fresh()->version);
        $this->assertSame('disabled', $state->fresh()->status);
        $this->post(route('admin.states.enable', $state))->assertRedirect();
        $this->assertSame(3, (int) $state->fresh()->version);
    }
}
