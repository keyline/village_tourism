<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Airport;
use App\Models\District;
use App\Models\Headquarter;
use App\Models\RailStation;
use App\Models\State;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class DistrictController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $stateId = $request->validate(['state_id' => ['nullable', 'integer', Rule::exists('states', 'id')]])['state_id'] ?? null;
        $districts = District::query()->with(['state:id,name', 'airports:id,name', 'railStations:id,name'])
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->when($stateId, fn ($query) => $query->where('state_id', $stateId))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.districts.index', ['districts' => $districts, 'search' => $search, 'stateId' => $stateId, 'states' => State::query()->orderBy('name')->get(['id', 'name']), 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.districts.form', $this->formData($request));
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $this->validatedDistrict($request);

        DB::transaction(function () use ($data): void {
            $district = District::create(collect($data)->only(['state_id', 'name', 'by_road', 'short_description', 'description'])->all());
            $this->syncSelections($district, $data);
        });

        return redirect()->route('admin.districts.index')->with('status', 'District added.');
    }

    public function edit(Request $request, District $district): View
    {
        abort_if($district->status !== 'active', 409);

        return view('admin.districts.form', [...$this->formData($request), 'district' => $district->load(['airports', 'railStations', 'headquarters', 'pins'])]);
    }

    public function update(Request $request, District $district): RedirectResponse
    {
        abort_if($district->status !== 'active', 409);
        $data = $this->validatedDistrict($request, $district);

        DB::transaction(function () use ($district, $data): void {
            $district->update(collect($data)->only(['state_id', 'name', 'by_road', 'short_description', 'description'])->all());
            $this->syncSelections($district, $data);
        });

        return redirect()->route('admin.districts.index')->with('status', 'District updated.');
    }

    public function disable(Request $request, District $district): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = District::query()->whereKey($district->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('District disabled.', ['district_id' => $district->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.districts.index')->with('status', 'District disabled.');
    }

    public function enable(Request $request, District $district): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = District::query()->whereKey($district->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('District enabled.', ['district_id' => $district->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.districts.index')->with('status', 'District enabled.');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'admin' => $request->attributes->get('admin_identity')['user'],
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(),
            'airports' => Airport::query()->where('status', 'active')->orderBy('name')->get(),
            'railStations' => RailStation::query()->where('status', 'active')->orderBy('name')->get(),
            'headquarters' => Headquarter::query()->where('status', 'active')->orderBy('name')->get(),
        ];
    }

    /** @return array<string, mixed> */
    private function validatedDistrict(Request $request, ?District $district = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['state_id', 'name', 'airport_ids', 'rail_station_ids', 'headquarter_ids', 'pins', 'by_road', 'short_description', 'description']) !== [], 422);

        return $request->validate([
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'name' => ['required', 'string', 'min:2', 'max:150', 'not_regex:/[<>\pC]/u', Rule::unique('districts')->where('state_id', $request->input('state_id'))->ignore($district?->id)],
            'by_road' => ['nullable', 'string', 'max:5000', 'not_regex:/[<>\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/'],
            'short_description' => ['nullable', 'string', 'max:500', 'not_regex:/[<>\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/'],
            'description' => ['nullable', 'string', 'max:10000', 'not_regex:/[<>\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/'],
            'airport_ids' => ['sometimes', 'array', 'list'],
            'airport_ids.*' => ['required', 'integer', 'distinct', Rule::exists('airports', 'id')->where('status', 'active')],
            'rail_station_ids' => ['sometimes', 'array', 'list'],
            'rail_station_ids.*' => ['required', 'integer', 'distinct', Rule::exists('rail_stations', 'id')->where('status', 'active')],
            'headquarter_ids' => ['sometimes', 'array', 'list'],
            'headquarter_ids.*' => ['required', 'integer', 'distinct', Rule::exists('headquarters', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'pins' => ['sometimes', 'array', 'list'],
            'pins.*' => ['required', 'regex:/^[1-9][0-9]{5}$/', 'distinct'],
        ]);
    }

    /** @param array<string, mixed> $data */
    private function syncSelections(District $district, array $data): void
    {
        $district->airports()->sync($data['airport_ids'] ?? []);
        $district->railStations()->sync($data['rail_station_ids'] ?? []);
        $district->headquarters()->sync($data['headquarter_ids'] ?? []);
        $district->pins()->delete();
        $district->pins()->createMany(array_map(fn (string $pin): array => ['pin' => $pin], $data['pins'] ?? []));
    }
}
