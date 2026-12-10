<?php

namespace App\Services;

use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;

class AdminPendingReviews
{
    /** @return array{counts: array<string, int>, total: int, listings: int, registeredVillagers: int, listingCounts: array<string, int>, registeredListings: int} */
    public function summary(Request $request): array
    {
        if ($request->attributes->has('adminPendingReviews')) {
            return $request->attributes->get('adminPendingReviews');
        }
        $counts = ['villagers' => VillagerProfile::query()->where('approval_status', 'pending')
            ->whereHas('user', fn (Builder $query): Builder => $query->where('role', 'villager'))->count()];
        $listingCounts = [];
        foreach (ContentModules::MODELS as $module => $model) {
            $aggregate = $model::query()->selectRaw(
                'COUNT(*) AS total_records, SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS pending_records',
                ['pending'],
            )->first();
            $counts[$module] = (int) $aggregate->pending_records;
            $listingCounts[$module] = (int) $aggregate->total_records;
        }
        $total = array_sum($counts);
        $registeredVillagers = VillagerProfile::query()
            ->whereHas('user', fn (Builder $query): Builder => $query->where('role', 'villager'))
            ->count();
        $summary = [
            'counts' => $counts,
            'total' => $total,
            'listings' => $total - $counts['villagers'],
            'registeredVillagers' => $registeredVillagers,
            'listingCounts' => $listingCounts,
            'registeredListings' => array_sum($listingCounts),
        ];
        $request->attributes->set('adminPendingReviews', $summary);

        return $summary;
    }
}
