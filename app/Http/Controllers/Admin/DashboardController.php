<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\TouristProfile;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Services\AdminPendingReviews;
use App\Services\AdminRefreshToken;
use App\Services\AdminToken;
use App\Services\ContentModules;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function home(Request $request, AdminToken $tokens): View
    {
        $identity = $tokens->verify($request->cookie('admin_token'));
        if ($identity) {
            $request->attributes->set('admin_identity', $identity);

            return $this->overview($request, $identity['user']);
        }

        return $request->cookie('admin_refresh') ? view('admin.resume') : view('admin.login-scenic');
    }

    public function show(Request $request): View
    {
        return $this->overview($request, $request->attributes->get('admin_identity')['user']);
    }

    private function overview(Request $request, User $admin): View
    {
        $registrations = VillagerProfile::query()->whereHas('user', fn ($query) => $query->where('role', 'villager'));

        $pending = app(AdminPendingReviews::class)->summary($request);

        return view('admin.dashboard', [
            'admin' => $admin,
            'registeredVillagerCount' => (clone $registrations)->count(),
            'pendingVillagerCount' => $pending['counts']['villagers'],
            'pendingListingCount' => $pending['listings'],
            'pendingReviewCount' => $pending['total'],
            'pendingListingCounts' => array_intersect_key($pending['counts'], ContentModules::MODELS),
            'listingLabels' => ContentModules::LABELS,
            'registeredTouristCount' => TouristProfile::query()->whereHas('user', fn ($query) => $query->where('role', 'tourist'))->count(),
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
