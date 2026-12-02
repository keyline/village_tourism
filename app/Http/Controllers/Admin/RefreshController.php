<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\AdminRefreshToken;
use App\Services\AdminToken;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;

class RefreshController extends Controller
{
    public function store(Request $request, AdminRefreshToken $refreshTokens, AdminToken $tokens): RedirectResponse
    {
        if (count($request->except(['_token'])) > 0) {
            return redirect()->route('admin.login');
        }

        $rotation = $refreshTokens->rotate($request->cookie('admin_refresh'));

        if (! $rotation) {
            return redirect()->route('admin.login')->withoutCookie('admin_token')->withoutCookie('admin_refresh');
        }

        $request->session()->regenerate();

        return redirect()->route('admin.dashboard')
            ->cookie('admin_token', $tokens->issue($rotation['admin']), 15, '/', null, ! app()->environment('local', 'testing'), true, false, 'strict')
            ->cookie($refreshTokens->cookie($rotation['token']));
    }
}
