<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Listing;
use App\Services\CategoryAdministration;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class CategoryController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $categories = Category::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->latest('id')->paginate(15)->withQueryString();

        return view('admin.categories.index', ['categories' => $categories, 'search' => $search, 'listingTypes' => Listing::TYPE_LABELS, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.categories.form', ['listingTypes' => Listing::TYPE_LABELS, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        $category = Category::create($this->validatedCategory($request));
        Log::info('Category added.', ['category_id' => $category->id, 'listing_types' => $category->listing_types,
            'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.categories.index')->with('status', 'Category added.');
    }

    public function edit(Request $request, Category $category): View
    {
        return view('admin.categories.form', ['category' => $category, 'listingTypes' => Listing::TYPE_LABELS, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, Category $category, CategoryAdministration $administration): RedirectResponse
    {
        $administration->update($category, $this->validatedCategory($request, $category), $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.categories.index')->with('status', 'Category updated.');
    }

    /** @return array{name: string, listing_types: list<string>} */
    private function validatedCategory(Request $request, ?Category $category = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name', 'listing_types']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('categories')->ignore($category?->id)],
            'listing_types' => ['required', 'array', 'list', 'min:1', 'max:4'],
            'listing_types.*' => ['required', 'string', 'distinct:strict', Rule::in(Listing::TYPES)],
        ], [
            'listing_types.required' => 'Choose at least one listing type.',
            'listing_types.*.in' => 'Choose a supported listing type.',
        ]);
    }
}
