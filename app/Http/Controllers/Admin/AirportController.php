<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Airport;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class AirportController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $airports = Airport::query()->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.airports.index', ['airports' => $airports, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.airports.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        Airport::create($this->validatedAirport($request));

        return redirect()->route('admin.airports.index')->with('status', 'Airport added.');
    }

    public function edit(Request $request, Airport $airport): View
    {
        abort_if($airport->status !== 'active', 409);

        return view('admin.airports.form', ['airport' => $airport, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, Airport $airport): RedirectResponse
    {
        abort_if($airport->status !== 'active', 409);

        $airport->update($this->validatedAirport($request, $airport));

        return redirect()->route('admin.airports.index')->with('status', 'Airport updated.');
    }

    public function disable(Request $request, Airport $airport): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = Airport::query()->whereKey($airport->id)->where('status', 'active')->update([
            'status' => 'disabled',
            'disabled_at' => now(),
            'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);

        Log::info('Airport disabled.', ['airport_id' => $airport->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.airports.index')->with('status', 'Airport disabled.');
    }

    public function enable(Request $request, Airport $airport): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $updated = Airport::query()->whereKey($airport->id)->where('status', 'disabled')->update([
            'status' => 'active',
            'disabled_at' => null,
            'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);

        Log::info('Airport enabled.', ['airport_id' => $airport->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.airports.index')->with('status', 'Airport enabled.');
    }

    /** @return array{name: string} */
    private function validatedAirport(Request $request, ?Airport $airport = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate(['name' => ['required', 'string', 'min:2', 'max:150', 'not_regex:/[<>\pC]/u', Rule::unique('airports')->ignore($airport?->id)]]);
    }
}
