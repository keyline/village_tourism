<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Headquarter;
use App\Models\State;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class HeadquarterController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $headquarters = Headquarter::query()->with('state:id,name')
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.headquarters.index', ['headquarters' => $headquarters, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.headquarters.form', ['states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']), 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        Headquarter::create($this->validatedHeadquarter($request));

        return redirect()->route('admin.headquarters.index')->with('status', 'HQ added.');
    }

    public function edit(Request $request, Headquarter $headquarter): View
    {
        abort_if($headquarter->status !== 'active', 409);

        return view('admin.headquarters.form', ['headquarter' => $headquarter, 'states' => State::query()->where('status', 'active')->orderBy('name')->get(['id', 'name']), 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, Headquarter $headquarter): RedirectResponse
    {
        abort_if($headquarter->status !== 'active', 409);
        $headquarter->update($this->validatedHeadquarter($request, $headquarter));

        return redirect()->route('admin.headquarters.index')->with('status', 'HQ updated.');
    }

    public function disable(Request $request, Headquarter $headquarter): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = Headquarter::query()->whereKey($headquarter->id)->where('status', 'active')->update([
            'status' => 'disabled',
            'disabled_at' => now(),
            'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);

        Log::info('HQ disabled.', ['headquarter_id' => $headquarter->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.headquarters.index')->with('status', 'HQ disabled.');
    }

    public function enable(Request $request, Headquarter $headquarter): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $updated = Headquarter::query()->whereKey($headquarter->id)->where('status', 'disabled')->update([
            'status' => 'active',
            'disabled_at' => null,
            'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);

        Log::info('HQ enabled.', ['headquarter_id' => $headquarter->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.headquarters.index')->with('status', 'HQ enabled.');
    }

    /** @return array{name: string, state_id: int} */
    private function validatedHeadquarter(Request $request, ?Headquarter $headquarter = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name', 'state_id']) !== [], 422);

        return $request->validate([
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'name' => ['required', 'string', 'min:2', 'max:150', 'not_regex:/[<>\pC]/u', Rule::unique('headquarters')->where('state_id', $request->input('state_id'))->ignore($headquarter?->id)],
        ]);
    }
}
