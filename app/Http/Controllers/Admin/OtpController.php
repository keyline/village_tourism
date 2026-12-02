<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\AdminOtpChallenge;
use App\Services\AdminRefreshToken;
use App\Services\AdminToken;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\View\View;

class OtpController extends Controller
{
    public function show(Request $request): View|RedirectResponse
    {
        $challenge = DB::table('admin_otp_challenges')->where('id', $request->session()->get('admin_challenge_id'))->first();

        if (! $challenge || $challenge->consumed_at) {
            return redirect()->route('admin.login');
        }

        $resendAvailableAt = Carbon::parse($challenge->last_sent_at)->addSeconds(AdminOtpChallenge::LIFETIME_SECONDS);

        return view('admin.otp', [
            'localCode' => app()->environment('local', 'testing') && now()->lessThan($challenge->expires_at)
                ? $request->session()->get('admin_local_otp') : null,
            'secondsUntilResend' => max(0, $resendAvailableAt->timestamp - now()->timestamp),
        ]);
    }

    public function store(Request $request, AdminToken $tokens, AdminRefreshToken $refreshTokens, AdminOtpChallenge $challenges): RedirectResponse
    {
        $data = $request->validate(['code' => ['required', 'digits:6']]);

        if (count($request->except(['_token', 'code'])) > 0) {
            return back()->withErrors(['code' => 'Invalid verification code.']);
        }

        $challengeId = $request->session()->get('admin_challenge_id');

        if (! is_string($challengeId)) {
            return redirect()->route('admin.login');
        }

        $admin = DB::transaction(function () use ($challengeId, $data, $challenges) {
            $challenge = DB::table('admin_otp_challenges')->where('id', $challengeId)->lockForUpdate()->first();

            if (! $challenge || $challenge->consumed_at || now()->greaterThanOrEqualTo($challenge->expires_at) || $challenge->failed_attempts >= 3) {
                return null;
            }

            $expected = $challenges->hash($challengeId, $data['code']);

            if (! hash_equals($challenge->code_hash, $expected)) {
                DB::table('admin_otp_challenges')->where('id', $challengeId)->update(['failed_attempts' => $challenge->failed_attempts + 1]);

                return null;
            }

            $admin = User::query()->find($challenge->user_id);

            if (! $admin || $admin->role !== 'super_admin' || ! $admin->is_active) {
                return null;
            }

            DB::table('admin_otp_challenges')->where('id', $challengeId)->update(['consumed_at' => now()]);

            return $admin;
        });

        if (! $admin) {
            return back()->withErrors(['code' => 'Invalid verification code.']);
        }

        $request->session()->forget(['admin_challenge_id', 'admin_local_otp']);
        $request->session()->regenerate();

        return redirect()->route('admin.dashboard')
            ->cookie('admin_token', $tokens->issue($admin), 15, '/', null, ! app()->environment('local', 'testing'), true, false, 'strict')
            ->cookie($refreshTokens->cookie($refreshTokens->issue($admin)));
    }

    public function resend(Request $request, AdminOtpChallenge $challenges): RedirectResponse
    {
        if (count($request->except(['_token'])) > 0) {
            return back()->withErrors(['code' => 'Unable to resend verification code.']);
        }

        $challengeId = $request->session()->get('admin_challenge_id');

        if (! is_string($challengeId)) {
            return redirect()->route('admin.login');
        }

        $replacement = DB::transaction(function () use ($challengeId, $challenges): ?array {
            $previous = DB::table('admin_otp_challenges')->where('id', $challengeId)->lockForUpdate()->first();

            if (! $previous || $previous->consumed_at
                || now()->lessThan(Carbon::parse($previous->last_sent_at)->addSeconds(AdminOtpChallenge::LIFETIME_SECONDS))) {
                return null;
            }

            $admin = User::query()->find($previous->user_id);

            if (! $admin || $admin->role !== 'super_admin' || ! $admin->is_active) {
                return null;
            }

            DB::table('admin_otp_challenges')->where('id', $challengeId)->update(['consumed_at' => now()]);

            return ['admin' => $admin, 'challenge' => $challenges->create($admin, $previous)];
        });

        if (! $replacement) {
            return back()->withErrors(['code' => 'Unable to resend verification code yet.']);
        }

        $challenges->send($replacement['admin'], $replacement['challenge']['code']);
        $request->session()->put('admin_challenge_id', $replacement['challenge']['id']);

        if (app()->environment('local', 'testing')) {
            $request->session()->put('admin_local_otp', $replacement['challenge']['code']);
        }

        return redirect()->route('admin.otp')->with('status', 'A new verification code is ready.');
    }
}
