<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class VillagerController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['pending', 'approved', 'rejected', 'deactivated'])],
            'village' => ['nullable', 'integer', 'exists:villages,id'],
        ]);
        $search = trim($filters['search'] ?? '');
        $status = $filters['status'] ?? '';
        $villageId = $filters['village'] ?? null;

        $registrations = VillagerProfile::query()
            ->whereHas('user', fn ($query) => $query->where('role', 'villager'))
            ->with(['user:id,name,is_active', 'village:id,name,district,state'])
            ->when($search !== '', function ($query) use ($search): void {
                $query->where(function ($query) use ($search): void {
                    $query->whereHas('user', fn ($user) => $user->where('name', 'like', "%{$search}%"))
                        ->orWhereHas('village', fn ($village) => $village->where('name', 'like', "%{$search}%"))
                        ->orWhere('phone', 'like', "%{$search}%")
                        ->orWhere('address', 'like', "%{$search}%");
                });
            })
            ->when($status === 'deactivated', fn ($query) => $query->whereHas('user', fn ($user) => $user->where('is_active', false)))
            ->when($status !== '' && $status !== 'deactivated', fn ($query) => $query->where('approval_status', $status)->whereHas('user', fn ($user) => $user->where('is_active', true)))
            ->when($villageId, fn ($query) => $query->where('village_id', $villageId))
            ->latest('id')->paginate(15)->withQueryString();

        return view('admin.villagers.index', [
            'registrations' => $registrations,
            'villages' => Village::query()->orderBy('name')->get(['id', 'name', 'district', 'state']),
            'search' => $search,
            'status' => $status,
            'villageId' => $villageId,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }
}
