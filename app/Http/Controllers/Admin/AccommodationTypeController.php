<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AccommodationType;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class AccommodationTypeController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $types = AccommodationType::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.accommodation-types.index', ['types' => $types, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.accommodation-types.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        AccommodationType::create($this->validatedType($request));

        return redirect()->route('admin.accommodation-types.index')->with('status', 'Accommodation type added.');
    }

    public function edit(Request $request, AccommodationType $accommodationType): View
    {
        abort_if($accommodationType->status !== 'active', 409);

        return view('admin.accommodation-types.form', ['type' => $accommodationType, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, AccommodationType $accommodationType): RedirectResponse
    {
        abort_if($accommodationType->status !== 'active', 409);
        $accommodationType->update($this->validatedType($request, $accommodationType));

        return redirect()->route('admin.accommodation-types.index')->with('status', 'Accommodation type updated.');
    }

    public function disable(Request $request, AccommodationType $accommodationType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = AccommodationType::query()->whereKey($accommodationType->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Accommodation type disabled.', ['accommodation_type_id' => $accommodationType->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.accommodation-types.index')->with('status', 'Accommodation type disabled.');
    }

    public function enable(Request $request, AccommodationType $accommodationType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = AccommodationType::query()->whereKey($accommodationType->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Accommodation type enabled.', ['accommodation_type_id' => $accommodationType->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.accommodation-types.index')->with('status', 'Accommodation type enabled.');
    }

    /** @return array{name: string} */
    private function validatedType(Request $request, ?AccommodationType $accommodationType = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('accommodation_types')->ignore($accommodationType?->id)],
        ]);
    }
}
