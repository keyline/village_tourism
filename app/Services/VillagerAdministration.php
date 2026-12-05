<?php

namespace App\Services;

use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class VillagerAdministration
{
    /** @param array<string, mixed> $data */
    public function update(VillagerProfile $profile, int $version, array $data, User $admin): void
    {
        DB::transaction(function () use ($profile, $version, $data, $admin): void {
            $registration = $this->lock($profile, $version);
            $villageIds = $data['village_ids'] ?? [$data['village_id']];
            $primaryVillageId = in_array($registration->village_id, array_map('intval', $villageIds), true) ? $registration->village_id : $villageIds[0];
            $existingIds = $registration->villages()->pluck('villages.id')->push($registration->village_id)->all();
            $villages = Village::query()->whereKey($villageIds)->lockForUpdate()->get();
            abort_unless($villages->count() === count($villageIds), 422, 'Choose valid villages.');
            abort_if($villages->contains(fn (Village $village): bool => $village->status !== 'active' && ! in_array($village->id, $existingIds, true)), 422, 'Choose active villages.');
            $registration->user->update(['name' => $data['name']]);
            $registration->forceFill([
                'address' => $data['address'] ?? null, 'village_id' => $primaryVillageId,
                'villager_type' => $data['villager_type'] ?? $registration->villager_type,
                'guide_type' => isset($data['villager_type']) ? ($data['villager_type'] === 'Guide Tour Agency' ? $data['guide_type'] : null) : $registration->guide_type,
                'other_type' => isset($data['villager_type']) ? ($data['villager_type'] === 'Others' ? $data['other_type'] : null) : $registration->other_type,
                'submission_version' => $registration->submission_version + 1,
            ])->save();
            $registration->villages()->sync($villageIds);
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
