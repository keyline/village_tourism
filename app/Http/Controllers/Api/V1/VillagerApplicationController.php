<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\SaveVillagerApplicationRequest;
use App\Http\Resources\VillagerApplicationResource;
use App\Models\District;
use App\Models\State;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class VillagerApplicationController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $phone = $request->attributes->get('villager_phone');
        $profile = VillagerProfile::query()->with(['user', 'stateRecord', 'districtRecord', 'village.stateRecord', 'village.districtRecord', 'villages.stateRecord', 'villages.districtRecord'])->where('phone', $phone)->first();

        return response()->json(['data' => [
            'phone' => $phone,
            'application' => $profile ? (new VillagerApplicationResource($profile))->resolve($request) : null,
        ]]);
    }

    public function store(SaveVillagerApplicationRequest $request): VillagerApplicationResource
    {
        $data = $request->validated();
        if (isset($data['first_name'])) {
            $data['name'] = trim($data['first_name'].' '.($data['last_name'] ?? ''));
        }
        $data['village_ids'] = array_map('intval', $data['village_ids'] ?? (isset($data['village_id']) ? [$data['village_id']] : []));
        $profile = DB::transaction(function () use ($request, $data): VillagerProfile {
            $phone = $request->attributes->get('villager_phone');
            // Lock the phone identity across separate sessions before creating a profile.
            DB::table('villager_otp_challenges')->where('phone', $phone)->lockForUpdate()->first();
            $session = DB::table('villager_sessions')->where('token_hash', $request->attributes->get('villager_session_hash'))->where('expires_at', '>', now())->lockForUpdate()->first();
            abort_unless($session, 401, 'Please sign in again.');
            $profile = VillagerProfile::withTrashed()->where('phone', $phone)->lockForUpdate()->first();
            abort_if($profile?->trashed(), 403, 'This enterprise account is unavailable. Please contact the SETU team.');
            abort_if($profile && $profile->approval_status !== 'rejected', 409, 'This application has already been submitted. Refresh its status.');
            abort_unless(($profile?->submission_version ?? 0) === (int) $data['submission_version'], 409, 'Your application has changed. Refresh and try again.');
            if (isset($data['state_id'])) {
                $state = State::query()->whereKey($data['state_id'])->where('status', 'active')->lockForUpdate()->first();
                abort_unless($state, 422, 'This state is unavailable. Refresh locations and try again.');
            }
            if (isset($data['district_id'])) {
                $district = District::query()->whereKey($data['district_id'])->where('state_id', $data['state_id'])->where('status', 'active')->lockForUpdate()->first();
                abort_unless($district, 422, 'This state or district is unavailable. Refresh locations and try again.');
            }
            $villages = Village::query()->active()->whereKey($data['village_ids'])
                ->when(isset($data['state_id']), fn ($query) => $query->where('state_id', $data['state_id'])->where('district_id', $data['district_id'] ?? null))
                ->orderBy('id')->lockForUpdate()->get();
            abort_unless($villages->count() === count($data['village_ids']), 422, 'A selected village is unavailable. Refresh locations and try again.');
            $primaryVillageId = $data['village_ids'][0] ?? null;
            $location = [
                'state_id' => $data['state_id'] ?? $villages->first()?->state_id,
                'district_id' => $data['district_id'] ?? $villages->first()?->district_id,
                'village_id' => $primaryVillageId,
            ];
            if ($profile) {
                $user = $profile->user()->lockForUpdate()->firstOrFail();
                abort_unless($user->role === 'villager' && $user->is_active, 403);
                $user->update(['name' => $data['name'], ...($request->usesOptionalLocationFields() ? ['email' => $data['email'] ?? null] : [])]);
                $profile->forceFill([
                    ...$location, 'address' => $data['address'] ?? $profile->address,
                    'approval_status' => 'pending', 'rejection_reason' => null,
                    'reviewed_by' => null, 'reviewed_at' => null,
                    'submission_version' => $profile->submission_version + 1,
                    'submitted_at' => now(),
                ])->save();
            } else {
                $user = User::create(['name' => $data['name'], 'email' => $data['email'] ?? null, 'password' => Str::random(64)]);
                $user->forceFill(['role' => 'villager'])->save();
                $profile = VillagerProfile::create([
                    'user_id' => $user->id, ...$location,
                    'address' => $data['address'] ?? null, 'phone' => $phone,
                ]);
                $profile->forceFill(['submitted_at' => now()])->save();
            }

            if (isset($data['villager_type'])) {
                $profile->forceFill([
                    'villager_type' => $data['villager_type'],
                    'guide_type' => $data['villager_type'] === 'Guide Tour Agency' ? $data['guide_type'] : null,
                    'other_type' => $data['villager_type'] === 'Others' ? $data['other_type'] : null,
                ])->save();
            }
            $profile->villages()->sync($data['village_ids']);

            return $profile->refresh()->load(['user', 'stateRecord', 'districtRecord', 'village.stateRecord', 'village.districtRecord', 'villages.stateRecord', 'villages.districtRecord']);
        }, 3);

        return new VillagerApplicationResource($profile);
    }

    public function destroy(Request $request): JsonResponse
    {
        abort_if($request->all() !== [], 422);
        DB::transaction(function () use ($request): void {
            $hash = $request->attributes->get('villager_session_hash');
            DB::table('villager_sessions')->where('token_hash', $hash)->lockForUpdate()->first();
            DB::table('push_devices')->where('session_hash', $hash)->delete();
            DB::table('villager_sessions')->where('token_hash', $hash)->delete();
        });

        return response()->json(['message' => 'Signed out.']);
    }
}
