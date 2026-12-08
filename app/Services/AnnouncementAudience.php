<?php

namespace App\Services;

use App\Models\Announcement;
use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Builder;

class AnnouncementAudience
{
    public function forVillager(VillagerProfile $profile): Builder
    {
        $now = now();
        $villageIds = $profile->villages()->pluck('villages.id')->push($profile->village_id)->filter()->unique()->all();

        return Announcement::query()
            ->where('starts_at', '<=', $now)
            ->where('expires_at', '>', $now)
            ->where(fn (Builder $query): Builder => $query->whereNull('ends_at')->orWhere('ends_at', '>=', $now))
            ->where(function (Builder $query) use ($profile, $villageIds): void {
                $query->whereJsonContains('target_audiences', 'all_users')
                    ->orWhereJsonContains('target_audiences', 'villagers')
                    ->orWhere(fn (Builder $selected): Builder => $selected->where(function (Builder $audiences): void {
                        $audiences->whereJsonContains('target_audiences', 'selected_users')
                            ->orWhereJsonContains('target_audiences', 'selected_villagers');
                    })
                        ->whereHas('selectedVillagers', fn (Builder $villagers): Builder => $villagers->whereKey($profile->id)))
                    ->orWhere(fn (Builder $location): Builder => $location->whereJsonContains('target_audiences', 'location_villagers')
                        ->whereHas('villages', fn (Builder $villages): Builder => $villages->whereIn('villages.id', $villageIds)));
            });
    }
}
