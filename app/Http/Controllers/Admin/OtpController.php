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
use Symfony\Component\Mailer\Exception\TransportExceptionInterface;

class OtpController extends Controller
{
    public function show(Request $request): View|RedirectResponse
    {
        $challenge = DB::table('admin_otp_challenges')->where('id', $request->session()->get('admin_challenge_id'))->first();

        if (! $challenge || $challenge->consumed_at) {
            return redirect()->route('admin.login');
        }

        if (now()->greaterThanOrEqualTo($challenge->expires_at)) {
            DB::table('users')->where('id', $challenge->user_id)->where('admin_otp_expires_at', '<=', now())->update([
                'admin_otp_code' => null,
                'admin_otp_expires_at' => null,
            ]);
        }

        $resendAvailableAt = Carbon::parse($challenge->last_sent_at)->addSeconds(AdminOtpChallenge::LIFETIME_SECONDS);

        return view('admin.otp', [
            'localCode' => app(AdminOtpChallenge::class)->usesLocalPreview() && now()->lessThan($challenge->expires_at)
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

                if ($challenge->failed_attempts + 1 >= 3) {
                    $challenges->clearDatabasePreview($challenge->user_id);
                }

                return null;
            }

            $admin = User::query()->find($challenge->user_id);

            if (! $admin || $admin->role !== 'super_admin' || ! $admin->is_active) {
                return null;
            }

            DB::table('admin_otp_challenges')->where('id', $challengeId)->update(['consumed_at' => now()]);
            $challenges->clearDatabasePreview($admin->id, $data['code']);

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

        $mailUnavailable = $challenges->usesDatabaseOnlyPreview();

        try {
            $challenges->send($replacement['admin'], $replacement['challenge']['code']);
        } catch (TransportExceptionInterface) {
            if (! $challenges->usesDatabasePreview()) {
                DB::table('admin_otp_challenges')->where('id', $replacement['challenge']['id'])->delete();
                $request->session()->forget(['admin_challenge_id', 'admin_local_otp']);

                return redirect()->route('admin.login')->withErrors(['email' => 'Verification is unavailable. Please try again later.']);
            }

            $mailUnavailable = true;
        }
        $request->session()->put('admin_challenge_id', $replacement['challenge']['id']);

        if ($challenges->usesLocalPreview()) {
            $request->session()->put('admin_local_otp', $replacement['challenge']['code']);
        }

        return redirect()->route('admin.otp')->with('status', $mailUnavailable
            ? 'Email delivery is unavailable. The current code is available in the local users table.'
            : 'A new verification code has been sent to your email.');
    }
}
