<?php

namespace App\Services;

use App\Models\Community;
use App\Models\TourType;
use Illuminate\Validation\ValidationException;

class TourMasterSelections
{
    /** @param list<int|string> $selectedIds
     * @return list<int>
     */
    public function communities(array $selectedIds, ?string $newName): array
    {
        $ids = array_map('intval', $selectedIds);
        if ($newName !== null && trim($newName) !== '') {
            $name = trim($newName);
            $community = Community::query()->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])->first();
            if ($community && $community->status !== 'active') {
                throw ValidationException::withMessages(['new_community_name' => 'This community is inactive. Activate it in Master first.']);
            }
            $ids[] = ($community ?? Community::query()->firstOrCreate(['name' => $name]))->id;
        }

        return array_values(array_unique($ids));
    }

    /** @param list<string> $selectedNames
     * @return list<string>
     */
    public function types(array $selectedNames, ?string $newName): array
    {
        $names = $selectedNames;
        if ($newName !== null && trim($newName) !== '') {
            $name = trim($newName);
            $type = TourType::query()->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])->first();
            if ($type && $type->status !== 'active') {
                throw ValidationException::withMessages(['new_tour_type_name' => 'This tour type is inactive. Activate it in Master first.']);
            }
            $names[] = ($type ?? TourType::query()->firstOrCreate(['name' => $name]))->name;
        }

        $names = array_values(array_unique($names));
        $types = TourType::query()->where('status', 'active')->whereIn('name', $names)->lockForUpdate()->get();
        if ($types->count() !== count($names)) {
            throw ValidationException::withMessages(['types' => 'A selected type changed or is inactive. Reload the type choices and try again.']);
        }

        return $names;
    }
}
