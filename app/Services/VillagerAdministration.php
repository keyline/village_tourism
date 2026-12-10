<?php

namespace App\Services;

use App\Models\User;
use App\Models\VillagerProfile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class VillagerAdministration
{
    /** @param array<string, mixed> $data */
    public function update(VillagerProfile $profile, int $version, array $data, User $admin): void
    {
        DB::transaction(function () use ($profile, $version, $data, $admin): void {
            $registration = $this->lock($profile, $version, $data['phone'] ?? null);
            $phone = $data['phone'] ?? $registration->phone;
            $phoneChanged = $phone !== $registration->phone;
            if ($phoneChanged) {
                $this->revokeAccess($registration->phone);
                $this->revokeAccess($phone);
            }
            $villageId = $data['village_id'] ?? null;
            $registration->user->update(['name' => $data['name'], 'email' => $data['email'] ?? null]);
            $registration->forceFill([
                'phone' => $phone,
                'address' => $data['address'] ?? null,
                'state_id' => $data['state_id'] ?? null,
                'district_id' => $data['district_id'] ?? null,
                'village_id' => $villageId,
                'villager_type' => null,
                'guide_type' => null,
                'other_type' => null,
                'submission_version' => $registration->submission_version + 1,
            ])->save();
            $registration->villages()->sync($villageId ? [$villageId] : []);
            $this->audit($phoneChanged ? 'updated with mobile number change' : 'updated', $registration, $admin);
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

    private function lock(VillagerProfile $profile, int $version, ?string $phone = null): VillagerProfile
    {
        DB::table('villager_otp_challenges')->whereIn('phone', array_unique([$profile->phone, $phone ?? $profile->phone]))->orderBy('phone')->lockForUpdate()->get();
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
