<?php

namespace App\Http\Middleware;

use App\Models\TouristProfile;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class AuthenticateTourist
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();
        abort_unless(is_string($token) && preg_match('/^[a-f0-9]{64}$/', $token), 401, 'Please sign in again.');
        $hash = hash('sha256', $token);
        $session = DB::table('tourist_sessions')->where('token_hash', $hash)->where('expires_at', '>', now())->first();
        abort_unless($session, 401, 'Your session has expired. Please sign in again.');
        $profile = TouristProfile::query()->with('user')->where('user_id', $session->user_id)->first();
        abort_unless($profile && $profile->user->role === 'tourist' && $profile->user->is_active && $profile->status === 'active', 403, 'This tourist account is unavailable. Please contact the SETU team.');
        abort_unless($profile->user->email === $session->email, 401, 'Please sign in again.');
        $request->attributes->set('tourist_profile', $profile);
        $request->attributes->set('tourist_session_hash', $hash);

        return $next($request);
    }
}
