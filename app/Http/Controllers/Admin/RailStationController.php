<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\RailStation;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class RailStationController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $stations = RailStation::query()->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.rail-stations.index', ['stations' => $stations, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.rail-stations.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        RailStation::create($this->validatedStation($request));

        return redirect()->route('admin.rail-stations.index')->with('status', 'Rail station added.');
    }

    public function edit(Request $request, RailStation $railStation): View
    {
        abort_if($railStation->status !== 'active', 409);

        return view('admin.rail-stations.form', ['station' => $railStation, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, RailStation $railStation): RedirectResponse
    {
        abort_if($railStation->status !== 'active', 409);

        $railStation->update($this->validatedStation($request, $railStation));

        return redirect()->route('admin.rail-stations.index')->with('status', 'Rail station updated.');
    }

    public function disable(Request $request, RailStation $railStation): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = RailStation::query()->whereKey($railStation->id)->where('status', 'active')->update([
            'status' => 'disabled',
            'disabled_at' => now(),
            'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);

        Log::info('Rail station disabled.', ['rail_station_id' => $railStation->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.rail-stations.index')->with('status', 'Rail station disabled.');
    }

    public function enable(Request $request, RailStation $railStation): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $updated = RailStation::query()->whereKey($railStation->id)->where('status', 'disabled')->update([
            'status' => 'active',
            'disabled_at' => null,
            'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);

        Log::info('Rail station enabled.', ['rail_station_id' => $railStation->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.rail-stations.index')->with('status', 'Rail station enabled.');
    }

    /** @return array{name: string} */
    private function validatedStation(Request $request, ?RailStation $railStation = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate(['name' => ['required', 'string', 'min:2', 'max:150', 'not_regex:/[<>\pC]/u', Rule::unique('rail_stations')->ignore($railStation?->id)]]);
    }
}
