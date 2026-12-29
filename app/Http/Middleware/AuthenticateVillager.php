<?php

namespace App\Http\Middleware;

use App\Models\VillagerProfile;
use App\Services\VillagerToken;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class AuthenticateVillager
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();
        $tokens = app(VillagerToken::class);
        $claims = $tokens->verify($token);
        abort_unless($claims, 401, 'Please sign in again.');
        $session = DB::table('villager_sessions')->where('token_hash', hash('sha256', $token))->where('expires_at', '>', now())->first();
        abort_unless($session && hash_equals($tokens->subject($session->phone), $claims['sub']), 401, 'Your session has expired. Please sign in again.');
        $profile = VillagerProfile::withTrashed()->with('user')->where('phone', $session->phone)->first();
        abort_if($profile && ($profile->trashed() || $profile->user->role !== 'villager' || ! $profile->user->is_active), 403, 'This enterprise account is unavailable. Please contact the SETU team.');
        $request->attributes->set('villager_phone', $session->phone);
        $request->attributes->set('villager_session_hash', $session->token_hash);

        return $next($request);
    }
}
