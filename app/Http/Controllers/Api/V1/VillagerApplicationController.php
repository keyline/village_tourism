<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\VillagerApplicationResource;
use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class VillagerApplicationController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $phone = $request->attributes->get('villager_phone');
        $profile = VillagerProfile::query()->with(['user', 'village'])->where('phone', $phone)->first();

        return response()->json(['data' => [
            'phone' => $phone,
            'application' => $profile ? (new VillagerApplicationResource($profile))->resolve($request) : null,
        ]]);
    }

    public function store(Request $request): VillagerApplicationResource
    {
        abort_if(array_diff(array_keys($request->all()), ['name', 'address', 'village_id', 'submission_version']) !== [], 422);
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'address' => ['required', 'string', 'min:10', 'max:300'],
            'village_id' => ['required', 'integer', Rule::exists('villages', 'id')->where('status', 'active')],
            'submission_version' => ['required', 'integer', 'min:0'],
        ]);
        $profile = DB::transaction(function () use ($request, $data): VillagerProfile {
            $phone = $request->attributes->get('villager_phone');
            // Lock the phone identity across separate sessions before creating a profile.
            DB::table('villager_otp_challenges')->where('phone', $phone)->lockForUpdate()->first();
            $session = DB::table('villager_sessions')->where('token_hash', $request->attributes->get('villager_session_hash'))->where('expires_at', '>', now())->lockForUpdate()->first();
            abort_unless($session, 401, 'Please sign in again.');
            $profile = VillagerProfile::withTrashed()->where('phone', $phone)->lockForUpdate()->first();
            abort_if($profile?->trashed(), 403, 'This villager account is unavailable. Please contact the SETU team.');
            abort_if($profile && $profile->approval_status !== 'rejected', 409, 'This application has already been submitted. Refresh its status.');
            abort_unless(($profile?->submission_version ?? 0) === (int) $data['submission_version'], 409, 'Your application has changed. Refresh and try again.');
            $village = Village::query()->active()->whereKey($data['village_id'])->lockForUpdate()->first();
            abort_unless($village, 422, 'This village is unavailable. Select another village.');
            if ($profile) {
                $user = $profile->user()->lockForUpdate()->firstOrFail();
                abort_unless($user->role === 'villager' && $user->is_active, 403);
                $user->update(['name' => $data['name']]);
                $profile->forceFill([
                    'address' => $data['address'], 'village_id' => $village->id,
                    'approval_status' => 'pending', 'rejection_reason' => null,
                    'reviewed_by' => null, 'reviewed_at' => null,
                    'submission_version' => $profile->submission_version + 1,
                    'submitted_at' => now(),
                ])->save();
            } else {
                $user = User::create(['name' => $data['name'], 'email' => null, 'password' => Str::random(64)]);
                $user->forceFill(['role' => 'villager'])->save();
                $profile = VillagerProfile::create([
                    'user_id' => $user->id, 'village_id' => $village->id,
                    'address' => $data['address'], 'phone' => $phone,
                ]);
                $profile->forceFill(['submitted_at' => now()])->save();
            }

            $profile->villages()->sync([$village->id]);

            return $profile->refresh()->load(['user', 'village']);
        }, 3);

        return new VillagerApplicationResource($profile);
    }

    public function destroy(Request $request): JsonResponse
    {
        abort_if($request->all() !== [], 422);
        DB::table('villager_sessions')->where('token_hash', $request->attributes->get('villager_session_hash'))->delete();

        return response()->json(['message' => 'Signed out.']);
    }
}
