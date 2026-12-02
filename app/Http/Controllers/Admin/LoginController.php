<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\AdminOtpChallenge;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\View\View;

class LoginController extends Controller
{
    public function show(): View
    {
        return view('admin.login-scenic');
    }

    public function store(Request $request, AdminOtpChallenge $challenges): RedirectResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email', 'max:255'],
            'password' => ['required', 'string'],
        ]);

        if (count($request->except(['_token', 'email', 'password'])) > 0) {
            return back()->withErrors(['email' => 'Invalid login details.']);
        }

        $admin = DB::transaction(function () use ($data): ?User {
            $user = User::query()->where('email', $data['email'])->lockForUpdate()->first();

            if (! $user || $user->role !== 'super_admin' || ! $user->is_active) {
                return null;
            }

            if ($user->locked_until?->isFuture()) {
                return null;
            }

            if ($user->locked_until) {
                $user->failed_login_attempts = 0;
                $user->locked_until = null;
            }

            if (! Hash::check($data['password'], $user->password)) {
                $user->failed_login_attempts++;

                if ($user->failed_login_attempts > 3) {
                    $user->locked_until = now()->addMinutes(15);
                }

                $user->save();

                return null;
            }

            $user->failed_login_attempts = 0;
            $user->locked_until = null;
            $user->save();

            return $user;
        });

        if (! $admin) {
            return back()->withErrors(['email' => 'Invalid login details.']);
        }

        if (! app()->environment('local', 'testing') && in_array(config('mail.default'), ['log', 'array'], true)) {
            return back()->withErrors(['email' => 'Verification is unavailable.']);
        }

        $challenge = DB::transaction(function () use ($admin, $challenges): array {
            DB::table('admin_otp_challenges')->where('user_id', $admin->id)->whereNull('consumed_at')->delete();

            return $challenges->create($admin);
        });

        $challenges->send($admin, $challenge['code']);

        $request->session()->regenerate();
        $request->session()->put('admin_challenge_id', $challenge['id']);

        if (app()->environment('local', 'testing')) {
            $request->session()->put('admin_local_otp', $challenge['code']);
        }

        return redirect()->route('admin.otp');
    }
}
