<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class TalukaController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $stateId = $request->validate(['state_id' => ['nullable', 'integer', Rule::exists('states', 'id')]])['state_id'] ?? null;
        $talukas = Taluka::query()->with(['state:id,name', 'district:id,name'])
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->when($stateId, fn ($query) => $query->where('state_id', $stateId))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.talukas.index', ['talukas' => $talukas, 'search' => $search, 'stateId' => $stateId, 'states' => State::query()->orderBy('name')->get(['id', 'name']), 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.talukas.form', $this->formData($request));
    }

    public function store(Request $request): RedirectResponse
    {
        Taluka::create($this->validatedTaluka($request));

        return redirect()->route('admin.talukas.index')->with('status', 'Taluka added.');
    }

    public function edit(Request $request, Taluka $taluka): View
    {
        abort_if($taluka->status !== 'active', 409);

        return view('admin.talukas.form', [...$this->formData($request), 'taluka' => $taluka]);
    }

    public function update(Request $request, Taluka $taluka): RedirectResponse
    {
        abort_if($taluka->status !== 'active', 409);
        $taluka->update($this->validatedTaluka($request, $taluka));

        return redirect()->route('admin.talukas.index')->with('status', 'Taluka updated.');
    }

    public function disable(Request $request, Taluka $taluka): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = Taluka::query()->whereKey($taluka->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Taluka disabled.', ['taluka_id' => $taluka->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.talukas.index')->with('status', 'Taluka disabled.');
    }

    public function enable(Request $request, Taluka $taluka): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = Taluka::query()->whereKey($taluka->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Taluka enabled.', ['taluka_id' => $taluka->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.talukas.index')->with('status', 'Taluka enabled.');
    }

    /** @return array<string, mixed> */
    private function formData(Request $request): array
    {
        return [
            'admin' => $request->attributes->get('admin_identity')['user'],
            'states' => State::query()->where('status', 'active')->orderBy('name')->get(),
            'districts' => District::query()->where('status', 'active')->orderBy('name')->get(['id', 'state_id', 'name']),
        ];
    }

    /** @return array{state_id: int, district_id: int, name: string} */
    private function validatedTaluka(Request $request, ?Taluka $taluka = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['state_id', 'district_id', 'name']) !== [], 422);

        return $request->validate([
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'name' => ['required', 'string', 'min:2', 'max:150', 'not_regex:/[<>\pC]/u', Rule::unique('talukas')->where('district_id', $request->input('district_id'))->ignore($taluka?->id)],
        ]);
    }
}
