<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Attraction;
use App\Models\AttractionType;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class AttractionTypeController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $types = AttractionType::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.attraction-types.index', ['types' => $types, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.attraction-types.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        AttractionType::create($this->validatedType($request));

        return redirect()->route('admin.attraction-types.index')->with('status', 'Attraction type added.');
    }

    public function edit(Request $request, AttractionType $attractionType): View
    {
        abort_if($attractionType->status !== 'active', 409);

        return view('admin.attraction-types.form', ['type' => $attractionType, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, AttractionType $attractionType): RedirectResponse
    {
        abort_if($attractionType->status !== 'active', 409);
        $data = $this->validatedType($request, $attractionType);
        abort_if($data['name'] !== $attractionType->name && Attraction::query()->whereJsonContains('types', $attractionType->name)->exists(), 409, 'This attraction type is used by an attraction. Add a new type instead.');
        $attractionType->update($data);

        return redirect()->route('admin.attraction-types.index')->with('status', 'Attraction type updated.');
    }

    public function disable(Request $request, AttractionType $attractionType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = AttractionType::query()->whereKey($attractionType->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Attraction type disabled.', ['attraction_type_id' => $attractionType->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.attraction-types.index')->with('status', 'Attraction type disabled.');
    }

    public function enable(Request $request, AttractionType $attractionType): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = AttractionType::query()->whereKey($attractionType->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Attraction type enabled.', ['attraction_type_id' => $attractionType->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.attraction-types.index')->with('status', 'Attraction type enabled.');
    }

    /** @return array{name: string} */
    private function validatedType(Request $request, ?AttractionType $attractionType = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('attraction_types')->ignore($attractionType?->id)],
        ]);
    }
}
