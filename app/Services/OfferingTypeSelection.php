<?php

namespace App\Services;

use App\Models\OfferingType;
use Illuminate\Validation\ValidationException;

class OfferingTypeSelection
{
    /** @param list<int|string> $selectedIds
     * @return list<int>
     */
    public function ids(array $selectedIds, ?string $newName): array
    {
        $ids = array_map('intval', $selectedIds);
        if ($newName !== null && trim($newName) !== '') {
            $name = trim($newName);
            $type = OfferingType::query()->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])->first();
            if ($type && $type->status !== 'active') {
                throw ValidationException::withMessages(['new_offering_type_name' => 'This offering type is inactive. Activate it in Master first.']);
            }
            $ids[] = ($type ?? OfferingType::query()->firstOrCreate(['name' => $name]))->id;
        }

        return array_values(array_unique($ids));
    }
}
