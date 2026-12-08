<?php

namespace App\Services;

use App\Models\AccommodationType;
use App\Models\AttractionType;
use App\Models\Category;
use App\Models\Community;
use App\Models\District;
use App\Models\EventType;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\State;
use App\Models\Taluka;
use App\Models\TourType;
use App\Models\Village;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class VillagerContent
{
    public function __construct(private ContentModules $modules, private VillagerListings $identities) {}

    public function owned(Request $request, string $module, int $id, bool $lock = false): Model
    {
        $owner = $this->identities->owner($request, $lock);
        $class = $this->modules->model($module);
        $query = $class::query()->where('created_by', $owner->user_id)->whereKey($id);

        return ($lock ? $query->lockForUpdate() : $query)->firstOrFail();
    }

    public function save(Request $request, string $module, ?int $id = null, bool $reactivate = false): Model
    {
        $this->identities->owner($request);
        $class = $this->modules->model($module);
        $this->decodeDetails($request);
        abort_if($request->hasAny(['villager_ids', 'created_by', 'status', 'reviewed_by', 'reviewed_at', '_method', '_token', 'new_community_name', 'new_tour_type_name', 'new_attraction_type_name', 'new_event_type_name', 'new_offering_type_name', 'new_product_category_name']), 422, 'Unexpected content fields.');
        $photos = app(AdminContentPhotos::class);
        $removedPaths = [];
        try {
            $record = DB::transaction(function () use ($request, $module, $id, $class, $reactivate, $photos, &$removedPaths): Model {
                $owner = $this->identities->owner($request, true);
                $record = $id === null ? new $class : $this->owned($request, $module, $id, true);
                if ($record->exists) {
                    $request->validate(['version' => ['required', 'integer', 'min:1']]);
                    abort_unless($record->version === $request->integer('version') && ($record->status === 'deactivated') === $reactivate, 409, 'This submission has changed. Reload it before continuing.');
                }
                $data = $this->modules->validate($request, $module, $record->exists ? $record : null);
                $photoData = $photos->validate($request, $record->exists ? $record : null);
                $this->lockChoices($request, $data, $module);
                $record->fill($data['attributes']);
                $record->forceFill(['created_by' => $owner->user_id, 'status' => 'pending',
                    'reviewed_by' => null, 'reviewed_at' => null, 'deactivated_by' => null, 'deactivated_at' => null,
                    'version' => $record->exists ? $record->version + 1 : 1])->save();
                $record->villages()->sync($data['village_ids']);
                $record->villagers()->syncWithoutDetaching([$owner->id]);
                if ($module === 'tours') {
                    $record->communities()->sync($data['community_ids']);
                }
                if (in_array($module, ['offerings', 'local-businesses'], true)) {
                    $record->offeringTypes()->sync($data['offering_type_ids']);
                }
                if ($module === 'local-businesses') {
                    $record->productCategories()->sync($data['product_category_ids']);
                }
                if ($module === 'accommodations') {
                    $record->contacts()->delete();
                    $record->contacts()->createMany(array_map(fn (string $number): array => ['number' => $number], $data['contact_numbers']));
                }
                $removedPaths = $photos->updateExisting($record->load('photos'), $photoData);
                $photos->save($record, $photoData);
                Log::info('Villager content submitted for review.', ['module' => $module, 'content_id' => $record->id, 'villager_profile_id' => $owner->id, 'version' => $record->version]);

                return $record->refresh()->load($this->modules->relations($module));
            }, 3);
        } catch (\Throwable $exception) {
            $photos->cleanup();
            throw $exception;
        }
        Storage::disk('local')->delete($removedPaths);

        return $record;
    }

    public function deactivate(Request $request, string $module, int $id): Model
    {
        abort_if(array_diff(array_keys($request->all()), ['version']) !== [], 422);
        $request->validate(['version' => ['required', 'integer', 'min:1']]);

        return DB::transaction(function () use ($request, $module, $id): Model {
            $record = $this->owned($request, $module, $id, true);
            abort_unless($record->version === $request->integer('version') && $record->status !== 'deactivated', 409, 'This submission has changed. Reload it before continuing.');
            $record->forceFill(['status' => 'deactivated', 'version' => $record->version + 1,
                'deactivated_by' => $record->created_by, 'deactivated_at' => now()])->save();
            Log::info('Villager content deactivated.', ['module' => $module, 'content_id' => $id, 'creator_id' => $record->created_by, 'version' => $record->version]);

            return $record->load($this->modules->relations($module));
        }, 3);
    }

    private function decodeDetails(Request $request): void
    {
        if (! $request->has('details')) {
            return;
        }
        abort_if(array_diff(array_keys($request->all()), ['details', 'photos']) !== [], 422, 'Unexpected content fields.');
        $request->validate(['details' => ['required', 'string', 'json']]);
        $details = json_decode($request->input('details'), true);
        if (! is_array($details) || array_is_list($details) || array_key_exists('photos', $details) || array_key_exists('details', $details)) {
            throw ValidationException::withMessages(['details' => 'Invalid submission details.']);
        }
        $request->replace([...$details, 'photos' => $request->input('photos', [])]);
    }

    /** @param array<string, mixed> $data */
    private function lockChoices(Request $request, array $data, string $module): void
    {
        foreach (['state_id' => State::class, 'district_id' => District::class, 'category_id' => Category::class,
            'taluka_id' => Taluka::class, 'accommodation_type_id' => AccommodationType::class] as $field => $model) {
            if ($request->filled($field)) {
                $choice = $model::query()->whereKey($request->input($field))->where('status', 'active')->lockForUpdate()->first();
                abort_unless($choice, 422, 'A selected option is unavailable. Refresh options and try again.');
                if (in_array($field, ['district_id', 'taluka_id'], true)) {
                    abort_unless($choice->state_id === $request->integer('state_id'), 422, 'Choose a location in the selected state.');
                }
                if ($field === 'taluka_id') {
                    abort_unless($choice->district_id === $request->integer('district_id'), 422, 'Choose a taluka in the selected district.');
                }
                if ($field === 'category_id') {
                    abort_unless(in_array($choice->name, Category::LISTING_NAMES, true), 422, 'Choose an available listing category.');
                }
            }
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $master = match ($module) {
                'tours' => TourType::class, 'attractions' => AttractionType::class, 'events' => EventType::class,
            };
            $names = $data['attributes']['types'] ?? [];
            $active = $master::query()->whereIn('name', $names)->where('status', 'active')->lockForUpdate()->get();
            abort_unless($names !== [] && $active->count() === count($names), 422, 'A selected type is unavailable. Refresh options and try again.');
        }
        foreach (['village_ids' => Village::class, 'community_ids' => Community::class, 'product_category_ids' => ProductCategory::class, 'offering_type_ids' => OfferingType::class] as $field => $model) {
            $ids = $data[$field] ?? [];
            $choices = $model::query()->whereKey($ids)->where('status', 'active')->lockForUpdate()->get();
            abort_unless($choices->count() === count($ids), 422, 'A selected option is unavailable. Refresh options and try again.');
            if ($field === 'village_ids') {
                abort_unless($choices->every(fn (Village $village): bool => $village->state_id === $request->integer('state_id') && $village->district_id === $request->integer('district_id')), 422, 'Choose villages in the selected district.');
            }
        }
    }
}
