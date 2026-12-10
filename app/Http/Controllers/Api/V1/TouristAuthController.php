<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\TouristProfileResource;
use App\Models\TouristProfile;
use App\Services\TouristAuthentication;
use Closure;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\RateLimiter;

class TouristAuthController extends Controller
{
    public function requestCode(Request $request, TouristAuthentication $authentication): JsonResponse
    {
        $this->allow($request, ['email']);
        $request->merge(['email' => is_string($request->input('email')) ? strtolower(trim($request->input('email'))) : $request->input('email')]);
        $data = $request->validate(['email' => ['required', 'string', 'email:rfc', 'max:254']]);
        $key = 'tourist-otp:'.hash('sha256', $data['email']);
        abort_if(RateLimiter::tooManyAttempts($key, 5), 429, 'Too many codes requested. Please try again later.');
        RateLimiter::hit($key, 3600);

        return response()->json(['data' => $authentication->requestCode($data['email'])]);
    }

    public function verify(Request $request, TouristAuthentication $authentication): JsonResponse
    {
        $this->allow($request, ['challenge_id', 'code']);
        $data = $request->validate(['challenge_id' => ['required', 'uuid'], 'code' => ['required', 'string', 'regex:/^[0-9]{6}$/']]);
        $session = $authentication->verify($data['challenge_id'], $data['code']);

        return response()->json(['data' => ['token' => $session['token'], 'profile' => (new TouristProfileResource($session['profile']))->resolve($request)]]);
    }

    public function show(Request $request): TouristProfileResource
    {
        return new TouristProfileResource($request->attributes->get('tourist_profile'));
    }

    public function update(Request $request): TouristProfileResource
    {
        $this->allow($request, ['name', 'phone', 'address', 'version']);
        $data = $request->validate(['name' => ['nullable', 'string', 'max:80'],
            'phone' => ['nullable', 'string', 'max:30', 'regex:/^\+?[0-9 ()-]+$/', function (string $attribute, mixed $value, Closure $fail): void {
                $length = strlen(preg_replace('/\D/', '', $value));
                if ($length < 7 || $length > 15) {
                    $fail('Enter a valid phone number with 7?15 digits.');
                }
            }], 'address' => ['nullable', 'string', 'max:1000'], 'version' => ['required', 'integer', 'min:1']]);
        $profile = DB::transaction(function () use ($request, $data): TouristProfile {
            $original = $request->attributes->get('tourist_profile');
            $user = $original->user()->lockForUpdate()->firstOrFail();
            $profile = TouristProfile::query()->whereKey($original->id)->lockForUpdate()->firstOrFail();
            abort_unless($user->role === 'tourist' && $user->is_active && $profile->status === 'active', 403);
            abort_unless(DB::table('tourist_sessions')->where('token_hash', $request->attributes->get('tourist_session_hash'))->where('email', $user->email)->where('expires_at', '>', now())->exists(), 401);
            abort_unless($profile->version === $data['version'], 409, 'Your profile has changed. Refresh it and try again.');
            $user->update(['name' => $data['name'] ?? '']);
            $profile->fill(['phone' => $data['phone'] ?? '', 'address' => $data['address'] ?? '']);
            $profile->forceFill(['version' => $profile->version + 1])->save();

            return $profile->setRelation('user', $user);
        }, 3);

        return new TouristProfileResource($profile);
    }

    public function destroy(Request $request): JsonResponse
    {
        DB::table('tourist_sessions')->where('token_hash', $request->attributes->get('tourist_session_hash'))->delete();

        return response()->json(['data' => ['signed_out' => true]]);
    }

    /** @param list<string> $fields */
    private function allow(Request $request, array $fields): void
    {
        abort_if(array_diff(array_keys($request->all()), $fields) !== [], 422);
    }
}
