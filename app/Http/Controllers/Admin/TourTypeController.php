<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Tour;
use App\Models\TourType;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class TourTypeController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $types = TourType::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.tour-types.index', ['types' => $types, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.tour-types.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        TourType::create($this->validatedType($request));

        return redirect()->route('admin.tour-types.index')->with('status', 'Tour type added.');
    }

    public function edit(Request $request, TourType $tourType): View
    {
        abort_if($tourType->status !== 'active', 409);

        return view('admin.tour-types.form', ['type' => $tourType, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, TourType $tourType): RedirectResponse
    {
        abort_if($tourType->status !== 'active', 409);
        $data = $this->validatedType($request, $tourType);
        abort_if($data['name'] !== $tourType->name && Tour::query()->whereJsonContains('types', $tourType->name)->exists(), 409, 'This tour type is used by a tour. Add a new type instead.');
        $tourType->update($data);

        return redirect()->route('admin.tour-types.index')->with('status', 'Tour type updated.');
    }

    public function disable(Request $request, TourType $tourType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = TourType::query()->whereKey($tourType->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Tour type disabled.', ['tour_type_id' => $tourType->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.tour-types.index')->with('status', 'Tour type disabled.');
    }

    public function enable(Request $request, TourType $tourType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = TourType::query()->whereKey($tourType->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Tour type enabled.', ['tour_type_id' => $tourType->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.tour-types.index')->with('status', 'Tour type enabled.');
    }

    /** @return array{name: string} */
    private function validatedType(Request $request, ?TourType $tourType = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('tour_types')->ignore($tourType?->id)],
        ]);
    }
}
