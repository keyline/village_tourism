<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\AdminRefreshToken;
use App\Services\AdminToken;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;

class RefreshController extends Controller
{
    public function store(Request $request, AdminRefreshToken $refreshTokens, AdminToken $tokens): RedirectResponse|JsonResponse
    {
        if (count($request->except(['_token'])) > 0) {
            return $request->expectsJson()
                ? response()->json(['message' => 'Unexpected refresh fields.'], 422)
                : redirect()->route('admin.login');
        }

        $identity = $tokens->verify($request->cookie('admin_token'));
        if ($request->expectsJson() && $identity && $identity['exp'] - now()->timestamp > 120) {
            return response()->json(['expires_in' => $identity['exp'] - now()->timestamp])->header('Cache-Control', 'no-store');
        }

        $rotation = $refreshTokens->rotate($request->cookie('admin_refresh'));
        if (! $rotation) {
            $response = $request->expectsJson()
                ? response()->json(['message' => 'Your session has expired. Please sign in again.'], 401)
                : redirect()->route('admin.login');

            return $response->withoutCookie('admin_token')->withoutCookie('admin_refresh');
        }

        // Keep the CSRF token valid for forms already open in other tabs.
        $request->session()->migrate(true);
        $response = $request->expectsJson()
            ? response()->json(['expires_in' => 900])
            : redirect()->intended(route('admin.dashboard'));

        return $response->header('Cache-Control', 'no-store')
            ->cookie('admin_token', $tokens->issue($rotation['admin']), 15, '/', null, ! app()->environment('local', 'testing'), true, false, 'strict')
            ->cookie($refreshTokens->cookie($rotation['token']));
    }
}
