<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Village;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class VillageController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $villages = Village::query()
            ->when($search !== '', function ($query) use ($search): void {
                $query->where(function ($query) use ($search): void {
                    $query->where('name', 'like', "%{$search}%")
                        ->orWhere('district', 'like', "%{$search}%")
                        ->orWhere('state', 'like', "%{$search}%");
                });
            })
            ->latest('id')->paginate(15)->withQueryString();

        return view('admin.villages.index', ['villages' => $villages, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.villages.form', ['admin' => $request->attributes->get('admin_identity')['user'], 'geography' => config('india_geography')]);
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $this->validatedVillage($request);
        Village::create($data);

        return redirect()->route('admin.villages.index')->with('status', 'Village added.');
    }

    public function edit(Request $request, Village $village): View
    {
        abort_if($village->status !== 'active', 409);

        return view('admin.villages.form', ['village' => $village, 'admin' => $request->attributes->get('admin_identity')['user'], 'geography' => config('india_geography')]);
    }

    public function update(Request $request, Village $village): RedirectResponse
    {
        abort_if($village->status === 'retired', 409);
        $village->update($this->validatedVillage($request, $village));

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

    /** @return array{name: string, district: string, state: string} */
    private function validatedVillage(Request $request, ?Village $village = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name', 'district', 'state']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'max:255', Rule::unique('villages')->where('district', $request->input('district'))->where('state', $request->input('state'))->ignore($village?->id)],
            'state' => ['required', 'string', Rule::in(array_keys(config('india_geography')))],
            'district' => ['required', 'string', Rule::in(config('india_geography.'.$request->input('state'), []))],
        ]);
    }
}
