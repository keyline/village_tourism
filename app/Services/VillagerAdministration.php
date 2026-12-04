<?php

namespace App\Services;

use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class VillagerAdministration
{
    /** @param array{name: string, address: string, village_id: int|string} $data */
    public function update(VillagerProfile $profile, int $version, array $data, User $admin): void
    {
        DB::transaction(function () use ($profile, $version, $data, $admin): void {
            $registration = $this->lock($profile, $version);
            $village = Village::query()->whereKey($data['village_id'])->lockForUpdate()->firstOrFail();
            abort_unless($village->status === 'active' || $village->id === $registration->village_id, 422, 'Choose an active village.');
            $registration->user->update(['name' => $data['name']]);
            $registration->forceFill([
                'address' => $data['address'], 'village_id' => $village->id,
                'submission_version' => $registration->submission_version + 1,
            ])->save();
            $this->audit('updated', $registration, $admin);
        }, 3);
    }

    public function setActive(VillagerProfile $profile, int $version, bool $active, User $admin): void
    {
        DB::transaction(function () use ($profile, $version, $active, $admin): void {
            $registration = $this->lock($profile, $version);
            abort_if($registration->user->is_active === $active, 409, 'This account has changed. Reload the page.');
            $registration->user->forceFill(['is_active' => $active])->save();
            $registration->increment('submission_version');
            $this->revokeAccess($registration->phone);
            $this->audit($active ? 'enabled' : 'disabled', $registration, $admin);
        }, 3);
    }

    public function remove(VillagerProfile $profile, int $version, User $admin): void
    {
        DB::transaction(function () use ($profile, $version, $admin): void {
            $registration = $this->lock($profile, $version);
            $registration->user->forceFill(['is_active' => false])->save();
            $registration->forceFill(['removed_by' => $admin->id, 'submission_version' => $registration->submission_version + 1])->save();
            $registration->delete();
            $this->revokeAccess($registration->phone);
            $this->audit('removed', $registration, $admin);
        }, 3);
    }

    private function lock(VillagerProfile $profile, int $version): VillagerProfile
    {
        DB::table('villager_otp_challenges')->where('phone', $profile->phone)->lockForUpdate()->first();
        $registration = VillagerProfile::query()->whereKey($profile->id)->lockForUpdate()->firstOrFail();
        $user = $registration->user()->lockForUpdate()->firstOrFail();
        abort_unless($user->role === 'villager', 404);
        abort_unless($registration->submission_version === $version, 409, 'This profile has changed. Reload the page before continuing.');
        $registration->setRelation('user', $user);

        return $registration;
    }

    private function revokeAccess(string $phone): void
    {
        DB::table('villager_otp_challenges')->where('phone', $phone)->update(['consumed_at' => now(), 'updated_at' => now()]);
        DB::table('villager_sessions')->where('phone', $phone)->delete();
    }

    private function audit(string $action, VillagerProfile $profile, User $admin): void
    {
        Log::info('Villager '.$action.'.', ['villager_profile_id' => $profile->id, 'admin_id' => $admin->id, 'version' => $profile->submission_version]);
    }
}
