<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Airport;
use App\Models\Community;
use App\Models\District;
use App\Models\Headquarter;
use App\Models\RailStation;
use App\Models\State;
use App\Models\Taluka;
use App\Models\Village;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class VillageController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $stateId = $request->validate(['state_id' => ['nullable', 'integer', Rule::exists('states', 'id')]])['state_id'] ?? null;
        $villages = Village::query()->with('taluka')
            ->when($search !== '', function ($query) use ($search): void {
                $query->where(function ($query) use ($search): void {
                    $query->where('name', 'like', "%{$search}%")
                        ->orWhere('district', 'like', "%{$search}%")
                        ->orWhere('state', 'like', "%{$search}%");
                });
            })
            ->when($stateId, fn ($query) => $query->where('state_id', $stateId))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.villages.index', ['villages' => $villages, 'search' => $search, 'stateId' => $stateId, 'states' => State::query()->orderBy('name')->get(['id', 'name']), 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.villages.form', $this->formData($request));
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $this->validatedVillage($request);
        DB::transaction(function () use ($data): void {
            $village = Village::create($data['attributes']);
            $village->airports()->sync($data['airport_ids']);
            $village->railStations()->sync($data['rail_station_ids']);
        });

        return redirect()->route('admin.villages.index')->with('status', 'Village added.');
    }

    public function edit(Request $request, Village $village): View
    {
        abort_if($village->status !== 'active', 409);

        $village->load(['airports', 'railStations']);

        return view('admin.villages.form', [...$this->formData($request), 'village' => $village]);
    }

    public function update(Request $request, Village $village): RedirectResponse
    {
        abort_if($village->status === 'retired', 409);
        $data = $this->validatedVillage($request, $village);
        DB::transaction(function () use ($village, $data): void {
            $village->update($data['attributes']);
            $village->airports()->sync($data['airport_ids']);
            $village->railStations()->sync($data['rail_station_ids']);
        });

        return redirect()->route('admin.villages.index')->with('status', 'Village updated.');
    }

    public function retire(Request $request, Village $village): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $updated = Village::query()->whereKey($village->id)->where('status', 'active')->update([
            'status' => 'retired',
            'retired_at' => now(),
            'retired_by' => $request->attributes->get('admin_identity')['user']->id,
        ]);

        abort_if($updated === 0, 409);

        Log::info('Village disabled.', [
            'village_id' => $village->id,
            'admin_id' => $request->attributes->get('admin_identity')['user']->id,
        ]);

        return redirect()->route('admin.villages.index')->with('status', 'Village disabled.');
    }

    public function enable(Request $request, Village $village): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $updated = Village::query()->whereKey($village->id)->where('status', 'retired')->update([
            'status' => 'active',
        ]);

        abort_if($updated === 0, 409);

        Log::info('Village enabled.', [
            'village_id' => $village->id,
            'admin_id' => $request->attributes->get('admin_identity')['user']->id,
        ]);

        return redirect()->route('admin.villages.index')->with('status', 'Village enabled.');
    }

    /** @return array{attributes: array<string, mixed>, airport_ids: array<int, int>, rail_station_ids: array<int, int>} */
    private function validatedVillage(Request $request, ?Village $village = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name', 'state_id', 'district_id', 'taluka_id', 'location_type', 'airport_ids', 'rail_station_ids', 'headquarter_id', 'hq_distance_km', 'latitude', 'longitude', 'community_id', 'short_description', 'description']) !== [], 422);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:255', 'not_regex:/[<>\pC]/u'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'taluka_id' => ['nullable', 'integer', Rule::exists('talukas', 'id')->where('district_id', $request->input('district_id'))->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'location_type' => ['required', Rule::in(['Town', 'Village'])],
            'airport_ids' => ['sometimes', 'array', 'list'],
            'airport_ids.*' => ['integer', 'distinct', Rule::exists('airports', 'id')->where('status', 'active')],
            'rail_station_ids' => ['sometimes', 'array', 'list'],
            'rail_station_ids.*' => ['integer', 'distinct', Rule::exists('rail_stations', 'id')->where('status', 'active')],
            'headquarter_id' => ['nullable', 'integer', Rule::exists('headquarters', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'hq_distance_km' => ['nullable', 'numeric', 'between:0,999999.99'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'community_id' => ['nullable', 'integer', Rule::exists('communities', 'id')->where('status', 'active')],
            'short_description' => ['nullable', 'string', 'max:500', 'not_regex:/[<>\pC]/u'],
            'description' => ['nullable', 'string', 'max:10000', 'not_regex:/[<>\pC]/u'],
        ]);

        $state = State::findOrFail($data['state_id']);
        $district = District::findOrFail($data['district_id']);
        if (Village::query()->where('name', $data['name'])->where('state', $state->name)->where('district', $district->name)
            ->when($village, fn ($query) => $query->whereKeyNot($village->id))->exists()) {
            throw ValidationException::withMessages(['name' => 'This village name already exists in the selected district.']);
        }

        $attributes = collect($data)->except(['airport_ids', 'rail_station_ids'])->all();
        $attributes['state'] = $state->name;
        $attributes['district'] = $district->name;

        return ['attributes' => $attributes, 'airport_ids' => $data['airport_ids'] ?? [], 'rail_station_ids' => $data['rail_station_ids'] ?? []];
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'admin' => $request->attributes->get('admin_identity')['user'],
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
            'talukas' => Taluka::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'district_id', 'name']),
            'airports' => Airport::query()->where('status', 'active')->orderBy('name')->get(),
            'railStations' => RailStation::query()->where('status', 'active')->orderBy('name')->get(),
            'headquarters' => Headquarter::query()->where('status', 'active')->orderBy('name')->get(),
            'communities' => Community::query()->where('status', 'active')->orderBy('name')->get(),
        ];
    }
}
