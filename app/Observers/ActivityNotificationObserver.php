<?php

namespace App\Observers;

use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\ActivityNotifications;
use App\Services\ContentModules;
use Illuminate\Database\Eloquent\Model;

class ActivityNotificationObserver
{
    public function __construct(private ActivityNotifications $notifications) {}

    public function updated(Model $model): void
    {
        if ($model instanceof VillagerProfile) {
            if (! $model->wasChanged('approval_status')) {
                return;
            }
            $title = match ($model->approval_status) {
                'approved' => 'Your application is approved',
                'rejected' => 'Your application needs changes',
                default => null,
            };
            $user = $model->user;
            if ($title && $user?->role === 'villager') {
                $this->notifications->send($user, 'application-reviewed', $title, 'Open your application to see the review.', []);
            }

            return;
        }
        if (! $model->wasChanged('status')) {
            return;
        }
        $title = match ($model->status) {
            'approved' => $model->getRawOriginal('status') === 'deactivated' ? 'Listing reactivated' : 'Listing approved',
            'deapproved' => 'Listing needs changes',
            'deactivated' => 'Listing deactivated',
            default => null,
        };
        $module = array_search($model::class, ContentModules::MODELS, true);
        $user = User::query()->find($model->created_by);
        if ($title && $module !== false && $user?->role === 'villager') {
            $this->notifications->send($user, 'listing-reviewed', $title, $model->name, ['id' => $model->id, 'module' => $module]);
        }
    }
}
