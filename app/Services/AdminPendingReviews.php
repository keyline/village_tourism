<?php

namespace App\Services;

use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;

class AdminPendingReviews
{
    /** @return array{counts: array<string, int>, total: int, listings: int} */
    public function summary(Request $request): array
    {
        if ($request->attributes->has('adminPendingReviews')) {
            return $request->attributes->get('adminPendingReviews');
        }
        $queries = ['villagers' => VillagerProfile::query()->where('approval_status', 'pending')
            ->whereHas('user', fn (Builder $query): Builder => $query->where('role', 'villager'))];
        foreach (ContentModules::MODELS as $module => $model) {
            $queries[$module] = $model::query()->where('status', 'pending');
        }
        $counts = [];
        foreach ($queries as $module => $query) {
            $counts[$module] = $query->count();
        }
        $total = array_sum($counts);
        $summary = ['counts' => $counts, 'total' => $total, 'listings' => $total - $counts['villagers']];
        $request->attributes->set('adminPendingReviews', $summary);

        return $summary;
    }
}
