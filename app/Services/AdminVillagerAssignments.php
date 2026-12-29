<?php

namespace App\Services;

use App\Models\VillagerProfile;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Validation\ValidationException;

class AdminVillagerAssignments
{
    /** @return Collection<int, object{id: int, name: string, village_ids: list<int>}> */
    public function options(): Collection
    {
        return VillagerProfile::query()
            ->whereHas('user', fn ($query) => $query->where('role', 'villager')->where('is_active', true))
            ->where(fn ($query) => $query->whereNotNull('village_id')->orWhereHas('villages'))
            ->with(['user:id,name', 'villages:id'])
            ->get(['id', 'user_id', 'village_id'])
            ->map(fn (VillagerProfile $profile): object => (object) [
                'id' => $profile->id,
                'name' => $profile->user->name,
                'village_ids' => collect($profile->villages->modelKeys())->push($profile->village_id)->filter()->unique()->values()->all(),
            ])->sortBy('name')->values();
    }

    /** @param list<int|string> $villageIds
     * @return list<int|string>
     */
    public function validatedIds(Request $request, array $villageIds): array
    {
        $data = $request->validate([
            'villager_ids' => ['sometimes', 'array', 'list'],
            'villager_ids.*' => ['required', 'integer', 'distinct', 'exists:villager_profiles,id'],
        ], [], ['villager_ids' => 'enterprises', 'villager_ids.*' => 'enterprise']);
        $ids = $data['villager_ids'] ?? [];
        if ($ids === []) {
            return [];
        }

        $allowedIds = VillagerProfile::query()->whereKey($ids)
            ->whereHas('user', fn ($query) => $query->where('role', 'villager')->where('is_active', true))
            ->where(fn ($query) => $query->whereIn('village_id', $villageIds)
                ->orWhereHas('villages', fn ($villages) => $villages->whereKey($villageIds)))
            ->pluck('id')->all();

        if (count($allowedIds) !== count($ids)) {
            throw ValidationException::withMessages(['villager_ids' => 'Choose enterprises linked to the selected villages.']);
        }

        return $ids;
    }
}
