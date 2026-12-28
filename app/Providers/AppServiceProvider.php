<?php

namespace App\Providers;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Observers\ActivityNotificationObserver;
use App\Services\AdminPendingReviews;
use App\Services\ContentModules;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\Facades\Gate;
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
        Relation::morphMap(ContentModules::MODELS);

        foreach (ContentModules::MODELS as $model) {
            $model::observe(ActivityNotificationObserver::class);
        }
        VillagerProfile::observe(ActivityNotificationObserver::class);

        Gate::define('submit-listing', function (User $user): bool {
            return $user->role === 'villager'
                && $user->is_active
                && VillagerProfile::query()
                    ->where('user_id', $user->id)
                    ->where('approval_status', 'approved')
                    ->whereHas('village', fn ($query) => $query->where('status', 'active'))
                    ->exists();
        });

        View::composer(['components.admin.navigation', 'admin.partials.pending-reviews'], function (BladeView $view): void {
            $summary = app(AdminPendingReviews::class)->summary(request());
            $view->with('pendingReviews', $summary);
            $view->with('pendingVillagerNavigationCount', $summary['counts']['villagers']);
        });
    }
}
