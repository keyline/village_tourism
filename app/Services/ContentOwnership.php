<?php

namespace App\Services;

use App\Models\User;
use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Model;

class ContentOwnership
{
    public function assertPublishable(Model $record): void
    {
        $creator = User::query()->whereKey($record->created_by)->lockForUpdate()->first();
        abort_unless($creator && $creator->is_active, 409, 'The creator account is unavailable.');
        if ($creator->role === 'super_admin') {
            return;
        }
        $profile = VillagerProfile::query()->where('user_id', $creator->id)->lockForUpdate()->first();
        abort_unless($creator->role === 'villager' && $profile && $profile->approval_status === 'approved', 409, 'The enterprise must be active and approved before this submission can be approved.');
    }
}
