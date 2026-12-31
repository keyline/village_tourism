<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\District;
use App\Models\State;
use App\Models\Village;
use App\Services\TouristCatalog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class VillagerLocationController extends Controller
{
    public function index(Request $request, TouristCatalog $catalog): JsonResponse
    {
        $filters = $request->validate(['state' => ['sometimes', 'string', 'max:255']]);
        $states = State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']);
        if (! isset($filters['state'])) {
            return response()->json(['data' => [
                'states' => $states->map(fn (State $state): array => ['id' => Str::slug($state->name), 'name' => $state->name, 'state_id' => $state->id]),
                'districts' => [], 'villages' => [],
            ], 'meta' => ['last_page' => 1]]);
        }
        $districts = District::query()->where('status', 'active')
            ->whereHas('state', fn ($query) => $query->where('status', 'active')->where('name', $filters['state'] ?? ''))
            ->orderBy('name')->get(['id', 'name', 'state_id']);
        $villages = Village::query()->active()->with(['stateRecord:id,name', 'districtRecord:id,name'])
            ->select(['villages.id', 'villages.name', 'villages.state_id', 'villages.district_id'])
            ->selectSub($catalog->villageListingAvailability(), 'has_listings')
            ->whereHas('stateRecord', fn ($query) => $query->where('status', 'active')->where('name', $filters['state'] ?? ''))
            ->whereHas('districtRecord', fn ($query) => $query->where('status', 'active')->whereColumn('districts.state_id', 'villages.state_id'))
            ->orderBy('district_id')->orderBy('name')->orderBy('id')->paginate(100);

        return response()->json(['data' => [
            'states' => $states->map(fn (State $state): array => ['id' => Str::slug($state->name), 'name' => $state->name, 'state_id' => $state->id]),
            'districts' => $districts->map(fn (District $district): array => ['id' => $district->id, 'name' => $district->name, 'state_id' => $district->state_id]),
            'villages' => $villages->getCollection()->map(fn (Village $village): array => [
                'id' => $village->id, 'name' => $village->name,
                'state' => $village->stateRecord->name, 'state_id' => $village->state_id,
                'district' => $village->districtRecord->name, 'district_id' => $village->district_id,
                'has_listings' => (bool) $village->getAttribute('has_listings'),
            ]),
        ], 'meta' => ['last_page' => $villages->lastPage()]]);
    }
}
