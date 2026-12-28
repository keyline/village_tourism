<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Support\Facades\DB;
use InvalidArgumentException;

trait HasListingTypes
{
    public static function bootHasListingTypes(): void
    {
        static::created(fn (Model $record) => $record->synchronizeListingTypes());
        static::updated(function (Model $record): void {
            if ($record->wasChanged('types')) {
                $record->synchronizeListingTypes();
            }
        });
    }

    public function listingTypes(): BelongsToMany
    {
        return $this->belongsToMany(match (static::class) {
            Tour::class => TourType::class,
            Attraction::class => AttractionType::class,
            Event::class => EventType::class,
        })->withPivot('position')->orderByPivot('position')->orderBy('id');
    }

    /** @return list<string> */
    public function getTypesAttribute(mixed $value): array
    {
        if (! $this->exists) {
            $names = json_decode($value ?? '[]', true, 512, JSON_THROW_ON_ERROR);

            return is_array($names) ? array_values($names) : [];
        }

        return $this->listingTypes->pluck('name')->all();
    }

    public function synchronizeListingTypes(): void
    {
        $names = json_decode($this->getAttributes()['types'] ?? '[]', false, 512, JSON_THROW_ON_ERROR);
        if (! is_array($names) || ! array_is_list($names)) {
            throw new InvalidArgumentException('Listing types must be a list of names.');
        }
        DB::transaction(function () use ($names): void {
            $class = $this->listingTypes()->getRelated()::class;
            $ids = [];
            foreach (array_unique($names) as $position => $name) {
                if (! is_string($name) || trim($name) === '' || mb_strlen($name) > 100) {
                    throw new InvalidArgumentException('A listing type name is invalid.');
                }
                $type = $class::query()->firstOrCreate(['name' => $name]);
                $ids[$type->id] ??= ['position' => $position];
            }
            $this->listingTypes()->sync($ids);
            $this->unsetRelation('listingTypes');
        });
    }
}
