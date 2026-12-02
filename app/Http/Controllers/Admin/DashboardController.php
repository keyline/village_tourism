<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\AdminRefreshToken;
use App\Services\AdminToken;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function show(Request $request): View
    {
        return view('admin.dashboard', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function destroy(Request $request, AdminToken $tokens, AdminRefreshToken $refreshTokens): RedirectResponse
    {
        $identity = $tokens->verify($request->cookie('admin_token'));

        if ($identity) {
            $tokens->revoke($identity['jti'], $identity['exp']);
        }

        $refreshTokens->revoke($request->cookie('admin_refresh'));
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('admin.login')->withoutCookie('admin_token')->withoutCookie('admin_refresh');
    }
}
