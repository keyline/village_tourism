<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\PushDevices;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PushDeviceController extends Controller
{
    public function store(Request $request, PushDevices $devices): JsonResponse
    {
        $this->allow($request, ['installation_key', 'fid', 'platform']);
        $data = $request->validate([
            'installation_key' => ['required', 'string', 'regex:/^[a-f0-9]{64}$/'],
            'fid' => ['required', 'string', 'regex:/^[A-Za-z0-9_-]{22}$/'],
            'platform' => ['required', 'in:android,ios'],
        ]);
        $user = $this->user($request);
        if ($user === null) {
            return response()->json(['data' => ['registered' => false]])->header('Cache-Control', 'private, no-store');
        }
        try {
            $bindingId = $devices->register($user, $this->sessionHash($request), $data['installation_key'], $data['fid'], $data['platform']);
        } catch (UniqueConstraintViolationException) {
            abort(409, 'Device registration changed. Please try again.');
        }

        return response()->json(['data' => ['registered' => true, 'binding_id' => $bindingId]])->header('Cache-Control', 'private, no-store');
    }

    public function destroy(Request $request, PushDevices $devices): JsonResponse
    {
        $this->allow($request, ['installation_key']);
        $data = $request->validate(['installation_key' => ['required', 'string', 'regex:/^[a-f0-9]{64}$/']]);
        $devices->remove($this->sessionHash($request), $data['installation_key']);

        return response()->json(['data' => ['registered' => false]])->header('Cache-Control', 'private, no-store');
    }

    private function user(Request $request): ?User
    {
        $tourist = $request->attributes->get('tourist_profile');

        return $tourist ? $tourist->user : VillagerProfile::query()->with('user')
            ->where('phone', $request->attributes->get('villager_phone'))->first()?->user;
    }

    private function sessionHash(Request $request): string
    {
        return $request->attributes->get('tourist_session_hash') ?? $request->attributes->get('villager_session_hash');
    }

    /** @param list<string> $fields */
    private function allow(Request $request, array $fields): void
    {
        abort_if(array_diff(array_keys($request->all()), $fields) !== [], 422, 'Unexpected device details.');
    }
}
