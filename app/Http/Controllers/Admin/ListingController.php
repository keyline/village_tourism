<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class ListingController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate([
            'type' => ['nullable', 'string', 'max:100'],
            'village' => ['nullable', 'integer', 'exists:villages,id'],
            'category' => ['nullable', 'integer', 'exists:categories,id'],
            'owner' => ['nullable', 'integer', 'exists:villager_profiles,id'],
            'status' => ['nullable', Rule::in(['draft', 'pending', 'approved', 'rejected', 'retired'])],
        ]);

        return view('admin.listings.index', [
            'filters' => $filters,
            'villages' => Village::query()->orderBy('name')->get(['id', 'name', 'district', 'state']),
            'categories' => Category::query()->orderBy('name')->get(['id', 'name']),
            'owners' => VillagerProfile::query()->whereHas('user', fn ($query) => $query->where('role', 'villager'))
                ->with('user:id,name')->get(['id', 'user_id'])->sortBy('user.name'),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }
}
