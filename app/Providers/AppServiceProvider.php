<?php

namespace App\Providers;

use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\View;
use Illuminate\Support\ServiceProvider;
use Illuminate\View\View as BladeView;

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
        View::composer('components.admin.navigation', function (BladeView $view): void {
            $attributes = request()->attributes;

            if (! $attributes->has('pendingVillagerNavigationCount')) {
                $attributes->set('pendingVillagerNavigationCount', VillagerProfile::query()
                    ->where('approval_status', 'pending')
                    ->whereHas('user', fn (Builder $query): Builder => $query->where('role', 'villager'))
                    ->count());
            }

            $view->with('pendingVillagerNavigationCount', $attributes->get('pendingVillagerNavigationCount'));
        });
    }
}
