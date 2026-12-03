<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\VillageResource;
use App\Models\Village;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class VillageController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'state' => ['sometimes', 'string', 'max:255'],
            'district' => ['sometimes', 'string', 'max:255'],
        ]);

        $villages = Village::query()->active()
            ->when(isset($filters['state']), fn ($query) => $query->where('state', $filters['state']))
            ->when(isset($filters['district']), fn ($query) => $query->where('district', $filters['district']))
            ->orderBy('state')->orderBy('district')->orderBy('name')->orderBy('id')
            ->paginate(100)->withQueryString();

        return VillageResource::collection($villages);
    }
}
