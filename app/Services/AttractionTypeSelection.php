<?php

namespace App\Services;

use App\Models\AttractionType;
use Illuminate\Validation\ValidationException;

class AttractionTypeSelection
{
    /** @param list<string> $selectedNames
     * @return list<string>
     */
    public function types(array $selectedNames, ?string $newName): array
    {
        $names = $selectedNames;
        if ($newName !== null && trim($newName) !== '') {
            $name = trim($newName);
            $type = AttractionType::query()->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])->first();
            if ($type && $type->status !== 'active') {
                throw ValidationException::withMessages(['new_attraction_type_name' => 'This attraction type is inactive. Activate it in Master first.']);
            }
            $names[] = ($type ?? AttractionType::query()->firstOrCreate(['name' => $name]))->name;
        }

        $names = array_values(array_unique($names));
        $types = AttractionType::query()->where('status', 'active')->whereIn('name', $names)->lockForUpdate()->get();
        if ($types->count() !== count($names)) {
            throw ValidationException::withMessages(['types' => 'A selected type changed or is inactive. Reload the type choices and try again.']);
        }

        return $names;
    }
}
