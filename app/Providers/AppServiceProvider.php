<?php

namespace App\Providers;

use App\Models\User;
use App\Models\VillagerProfile;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Gate::define('submit-listing', function (User $user): bool {
            return $user->role === 'villager'
                && $user->is_active
                && VillagerProfile::query()
                    ->where('user_id', $user->id)
                    ->where('approval_status', 'approved')
                    ->whereHas('village', fn ($query) => $query->where('status', 'active'))
                    ->exists();
        });
    }
}
