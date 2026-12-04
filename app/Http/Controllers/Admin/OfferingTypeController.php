<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\OfferingType;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class OfferingTypeController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $types = OfferingType::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.offering-types.index', ['types' => $types, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.offering-types.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        OfferingType::create($this->validatedType($request));

        return redirect()->route('admin.offering-types.index')->with('status', 'Offering type added.');
    }

    public function edit(Request $request, OfferingType $offeringType): View
    {
        abort_if($offeringType->status !== 'active', 409);

        return view('admin.offering-types.form', ['type' => $offeringType, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, OfferingType $offeringType): RedirectResponse
    {
        abort_if($offeringType->status !== 'active', 409);
        $offeringType->update($this->validatedType($request, $offeringType));

        return redirect()->route('admin.offering-types.index')->with('status', 'Offering type updated.');
    }

    public function disable(Request $request, OfferingType $offeringType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = OfferingType::query()->whereKey($offeringType->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Offering type disabled.', ['offering_type_id' => $offeringType->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.offering-types.index')->with('status', 'Offering type disabled.');
    }

    public function enable(Request $request, OfferingType $offeringType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = OfferingType::query()->whereKey($offeringType->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Offering type enabled.', ['offering_type_id' => $offeringType->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.offering-types.index')->with('status', 'Offering type enabled.');
    }

    /** @return array{name: string} */
    private function validatedType(Request $request, ?OfferingType $offeringType = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('offering_types')->ignore($offeringType?->id)],
        ]);
    }
}
