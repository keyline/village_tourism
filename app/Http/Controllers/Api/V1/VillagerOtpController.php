<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\VillagerApplicationResource;
use App\Models\VillagerProfile;
use App\Services\VillagerOtp;
use App\Services\VillagerSession;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;

class VillagerOtpController extends Controller
{
    public function store(Request $request, VillagerOtp $otp): JsonResponse
    {
        abort_if(array_diff(array_keys($request->all()), ['phone']) !== [], 422);
        $data = $request->validate(['phone' => ['required', 'string', 'regex:/\\A[6-9][0-9]{9}\\z/']]);
        $key = 'villager-otp:'.hash('sha256', $data['phone']);
        abort_if(RateLimiter::tooManyAttempts($key, 5), 429, 'Too many codes requested. Please try again later.');
        $challenge = $otp->request($data['phone']);
        RateLimiter::hit($key, 3600);

        return response()->json(['data' => $challenge]);
    }

    public function verify(Request $request, VillagerOtp $otp, VillagerSession $sessions): JsonResponse
    {
        abort_if(array_diff(array_keys($request->all()), ['challenge_id', 'code']) !== [], 422);
        $data = $request->validate([
            'challenge_id' => ['required', 'uuid'],
            'code' => ['required', 'string', 'regex:/^[0-9]{6}$/'],
        ]);

        $token = $otp->verify($data['challenge_id'], $data['code'], $sessions);
        $phone = DB::table('villager_sessions')->where('token_hash', hash('sha256', $token))->value('phone');
        $profile = VillagerProfile::withTrashed()->with(['user', 'stateRecord', 'districtRecord', 'village.stateRecord', 'village.districtRecord', 'villages.stateRecord', 'villages.districtRecord'])->where('phone', $phone)->first();
        if ($profile && ($profile->trashed() || $profile->user->role !== 'villager' || ! $profile->user->is_active)) {
            DB::table('villager_sessions')->where('token_hash', hash('sha256', $token))->delete();
            abort(403, 'This enterprise account is unavailable. Please contact the SETU team.');
        }

        return response()->json(['data' => [
            'token' => $token, 'phone' => $phone,
            'application' => $profile ? (new VillagerApplicationResource($profile))->resolve($request) : null,
        ]]);
    }
}
