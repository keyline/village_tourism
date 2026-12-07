<?php

namespace App\Services;

use App\Models\EventType;
use Illuminate\Validation\ValidationException;

class EventTypeSelection
{
    /** @param list<string> $selectedNames
     * @return list<string>
     */
    public function types(array $selectedNames, ?string $newName): array
    {
        $names = $selectedNames;
        if ($newName !== null && trim($newName) !== '') {
            $name = trim($newName);
            $type = EventType::query()->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])->first();
            if ($type && $type->status !== 'active') {
                throw ValidationException::withMessages(['new_event_type_name' => 'This event type is inactive. Activate it in Master first.']);
            }
            $names[] = ($type ?? EventType::query()->firstOrCreate(['name' => $name]))->name;
        }

        return array_values(array_unique($names));
    }
}
