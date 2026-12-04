<?php

namespace Database\Seeders;

use App\Models\Listing;
use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Seeder;

class ListingSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment(['local', 'testing'])) {
            return;
        }
        $owner = VillagerProfile::query()->where('approval_status', 'approved')
            ->whereHas('user', fn (Builder $query): Builder => $query->where('role', 'villager')->where('is_active', true))
            ->whereHas('village', fn (Builder $query): Builder => $query->where('status', 'active'))->first();
        if ($owner) {
            Listing::factory()->count(3)->create(['villager_profile_id' => $owner->id]);
        }
    }
}
