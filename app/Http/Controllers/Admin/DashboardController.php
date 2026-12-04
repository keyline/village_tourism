<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminRefreshToken;
use App\Services\AdminToken;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function home(Request $request, AdminToken $tokens): View
    {
        $identity = $tokens->verify($request->cookie('admin_token'));
        if ($identity) {
            return $this->overview($identity['user']);
        }

        return $request->cookie('admin_refresh') ? view('admin.resume') : view('admin.login-scenic');
    }

    public function show(Request $request): View
    {
        return $this->overview($request->attributes->get('admin_identity')['user']);
    }

    private function overview(User $admin): View
    {
        $registrations = VillagerProfile::query()->whereHas('user', fn ($query) => $query->where('role', 'villager'));

        return view('admin.dashboard', [
            'admin' => $admin,
            'registeredVillagerCount' => (clone $registrations)->count(),
            'pendingVillagerCount' => (clone $registrations)->where('approval_status', 'pending')->count(),
        ]);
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
