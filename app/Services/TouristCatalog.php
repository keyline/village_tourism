<?php

namespace App\Services;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class TouristCatalog
{
    public const EXPLORE_MODULES = [
        'experience' => ['tours', 'local-businesses'],
        'accommodation' => ['accommodations'],
        'events' => ['events'],
    ];

    public function __construct(private ContentModules $modules) {}

    public function villageListingAvailability(): QueryBuilder
    {
        $available = DB::query()->selectRaw('1');
        foreach (ContentModules::MODELS as $class) {
            $model = new $class;
            $relation = $model->villages();
            $listing = $model->newQuery()
                ->where($model->getTable().'.status', 'approved')
                ->join($relation->getTable(), $relation->getQualifiedForeignPivotKeyName(), '=', $model->getQualifiedKeyName())
                ->whereColumn($relation->getQualifiedRelatedPivotKeyName(), 'villages.id')
                ->selectRaw('1');
            $available->orWhereExists($listing->toBase());
        }

        return $available;
    }

    public function activeVillage(Builder $query): void
    {
        $query->where('villages.status', 'active')
            ->whereHas('stateRecord', fn (Builder $state) => $state->where('status', 'active'))
            ->whereHas('districtRecord', fn (Builder $district) => $district->where('status', 'active')->whereColumn('districts.state_id', 'villages.state_id'));
    }

    /** @param array<string, mixed> $filters */
    public function query(string $module, array $filters = []): Builder
    {
        $class = $this->modules->model($module);
        $query = $class::query()->where('status', 'approved');
        $village = function (Builder $location) use ($filters): void {
            $this->activeVillage($location);
            foreach (['state_id', 'district_id'] as $key) {
                if (! empty($filters[$key])) {
                    $location->where('villages.'.$key, $filters[$key]);
                }
            }
            if (! empty($filters['village_id'])) {
                $location->where('villages.id', $filters['village_id']);
            }
        };
        $query->where(function (Builder $locations) use ($module, $filters, $village): void {
            $locations->whereHas('villages', $village);
            if ($module === 'accommodations' && empty($filters['village_id'])) {
                $locations->orWhere(function (Builder $withoutVillage) use ($filters): void {
                    $withoutVillage->whereDoesntHave('villages')->whereHas('taluka', function (Builder $taluka) use ($filters): void {
                        $taluka->where('status', 'active')
                            ->whereHas('state', fn (Builder $state) => $state->where('status', 'active'))
                            ->whereHas('district', fn (Builder $district) => $district->where('status', 'active')->whereColumn('districts.state_id', 'talukas.state_id'));
                        foreach (['state_id', 'district_id'] as $key) {
                            if (! empty($filters[$key])) {
                                $taluka->where($key, $filters[$key]);
                            }
                        }
                    });
                });
            }
        });
        if (isset($filters['community']) && $filters['community'] !== '') {
            if ($module !== 'tours') {
                return $query->whereRaw('1 = 0');
            }
            $query->whereHas('communities', fn (Builder $community) => $community->where('name', $filters['community']));
        }
        if (isset($filters['category']) && $filters['category'] !== '') {
            $category = $filters['category'];
            if (in_array($module, ['tours', 'attractions', 'events'], true)) {
                $query->whereHas('listingTypes', fn (Builder $type) => $type->where('name', $category));
            } else {
                $relation = $module === 'accommodations' ? 'accommodationType' : 'offeringTypes';
                $query->whereHas($relation, fn (Builder $type) => $type->where('name', $category));
            }
        }
        $words = preg_split('/\s+/u', trim($filters['q'] ?? ''), -1, PREG_SPLIT_NO_EMPTY);
        foreach ($words as $word) {
            $pattern = '%'.str_replace(['!', '%', '_'], ['!!', '!%', '!_'], mb_strtolower($word)).'%';
            $query->where(function (Builder $search) use ($module, $pattern): void {
                $columns = ['name', 'description', 'short_description'];
                if (in_array($module, ['tours', 'attractions', 'events'], true)) {
                    $search->orWhereHas('listingTypes', fn (Builder $type) => $type->whereRaw("LOWER(name) LIKE ? ESCAPE '!'", [$pattern]));
                }
                foreach ($columns as $column) {
                    $search->orWhereRaw("LOWER($column) LIKE ? ESCAPE '!'", [$pattern]);
                }
                $search->orWhereHas('villages', function (Builder $village) use ($pattern): void {
                    $this->activeVillage($village);
                    $village->where(function (Builder $names) use ($pattern): void {
                        foreach (['name', 'state', 'district'] as $column) {
                            $names->orWhereRaw("LOWER(villages.$column) LIKE ? ESCAPE '!'", [$pattern]);
                        }
                    });
                });
                foreach (match ($module) {
                    'offerings' => ['offeringTypes'],
                    'local-businesses' => ['offeringTypes', 'productCategories'],
                    'accommodations' => ['accommodationType', 'taluka'],
                    'tours' => ['communities'],
                    default => [],
                } as $relation) {
                    $search->orWhereHas($relation, fn (Builder $related) => $related->whereRaw("LOWER(name) LIKE ? ESCAPE '!'", [$pattern]));
                }
            });
        }

        return $query;
    }

    /** @return array<int|string, mixed> */
    public function relations(string $module): array
    {
        return [...$this->modules->relations($module), 'creator.villagerProfile', 'villagers.user', 'villages' => function (BelongsToMany $relation): void {
            $this->activeVillage($relation->getQuery());
        }];
    }

    /** @param array<string, mixed> $filters */
    public function listings(array $filters): LengthAwarePaginator
    {
        $nearest = ($filters['sort'] ?? null) === 'nearest';
        $nearby = isset($filters['latitude'], $filters['longitude'], $filters['radius_km']);
        $union = null;
        $tabModules = self::EXPLORE_MODULES[$filters['explore_tab'] ?? ''] ?? null;
        foreach (ContentModules::MODELS as $module => $class) {
            if (! empty($filters['module']) && $filters['module'] !== $module) {
                continue;
            }
            if (empty($filters['module']) && ($filters['exclude_module'] ?? null) === $module) {
                continue;
            }
            if (empty($filters['module']) && $tabModules !== null && ! in_array($module, $tabModules, true)) {
                continue;
            }
            $part = $this->query($module, $filters)->select(['id', 'name', 'updated_at'])->selectRaw('? AS module', [$module]);
            if ($nearby) {
                $part->whereBetween('latitude', [-90, 90])->whereBetween('longitude', [-180, 180])
                    ->selectRaw('(COS(RADIANS(?)) * COS(RADIANS(latitude)) * COS(RADIANS(longitude) - RADIANS(?)) + SIN(RADIANS(?)) * SIN(RADIANS(latitude))) AS proximity_cosine', [$filters['latitude'], $filters['longitude'], $filters['latitude']]);
            }
            $part = $part->toBase();
            $union = $union === null ? $part : $union->unionAll($part);
        }
        if ($union === null) {
            return (new LengthAwarePaginator([], 0, 10, options: ['path' => LengthAwarePaginator::resolveCurrentPath()]))->withQueryString();
        }
        $catalog = DB::query()->fromSub($union, 'catalog');
        if ($nearby) {
            $distances = $catalog->select('catalog.*')->selectRaw('6371 * ACOS(CASE WHEN proximity_cosine > 1 THEN 1 WHEN proximity_cosine < -1 THEN -1 ELSE proximity_cosine END) AS distance_km');
            $catalog = DB::query()->fromSub($distances, 'nearby_catalog')
                ->whereRaw('distance_km <= CAST(? AS DECIMAL(10, 4))', [$filters['radius_km']]);
        }
        $total = null;
        if (($filters['explore_tab'] ?? null) === 'experience' && empty($filters['module'])) {
            $total = (clone $catalog)->count();
            $moduleOrder = match ($filters['sort'] ?? 'newest') {
                'nearest' => 'distance_km ASC, id ASC',
                'name' => 'name ASC, id ASC',
                default => 'updated_at DESC, id ASC',
            };
            $ranked = $catalog->select('*')
                ->selectRaw('ROW_NUMBER() OVER (PARTITION BY module ORDER BY '.$moduleOrder.') AS module_position');
            $catalog = DB::query()->fromSub($ranked, 'ranked_catalog')
                ->orderBy('module_position')->orderByRaw('CASE WHEN module = ? THEN 0 ELSE 1 END', ['tours']);
        } elseif ($nearest) {
            $catalog->orderBy('distance_km')->orderBy('module')->orderBy('id');
        } else {
            $catalog->when(($filters['sort'] ?? 'newest') === 'name', fn ($query) => $query->orderBy('name'), fn ($query) => $query->orderByDesc('updated_at'))
                ->orderBy('module')->orderBy('id');
        }
        $rows = $catalog->paginate(10, total: $total)->withQueryString();
        $records = [];
        foreach ($rows->getCollection()->groupBy('module') as $module => $group) {
            foreach ($this->query($module, $filters)->whereKey($group->pluck('id'))->with($this->relations($module))->get() as $record) {
                $records[$module.':'.$record->id] = $record;
            }
        }
        $rows->setCollection($rows->getCollection()->map(function ($row) use ($records, $nearby): ?Model {
            $record = $records[$row->module.':'.$row->id] ?? null;
            if ($record !== null && $nearby) {
                $record->setAttribute('distance_km', (float) $row->distance_km);
            }

            return $record;
        })->filter()->values());

        return $rows;
    }

    public function find(string $module, int $id): Model
    {
        return $this->query($module)->with([
            ...$this->relations($module),
            'villages.airports' => fn (BelongsToMany $relation) => $relation->where('airports.status', 'active')->orderBy('airports.name'),
            'villages.railStations' => fn (BelongsToMany $relation) => $relation->where('rail_stations.status', 'active')->orderBy('rail_stations.name'),
        ])->findOrFail($id);
    }
}
