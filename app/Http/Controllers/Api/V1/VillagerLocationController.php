<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\State;
use App\Models\Village;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class VillagerLocationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate(['state' => ['sometimes', 'string', 'max:255']]);
        $states = State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']);
        $villages = Village::query()->active()->with(['stateRecord', 'districtRecord'])
            ->whereHas('stateRecord', fn ($query) => $query->where('status', 'active')->where('name', $filters['state'] ?? ''))
            ->whereHas('districtRecord', fn ($query) => $query->where('status', 'active')->whereColumn('districts.state_id', 'villages.state_id'))
            ->orderBy('district_id')->orderBy('name')->orderBy('id')->paginate(100);

        return response()->json(['data' => [
            'states' => $states->map(fn (State $state): array => ['id' => Str::slug($state->name), 'name' => $state->name]),
            'villages' => $villages->getCollection()->map(fn (Village $village): array => [
                'id' => $village->id, 'name' => $village->name,
                'state' => $village->stateRecord->name, 'state_id' => $village->state_id,
                'district' => $village->districtRecord->name, 'district_id' => $village->district_id,
            ]),
        ], 'meta' => ['last_page' => $villages->lastPage()]]);
    }
}
