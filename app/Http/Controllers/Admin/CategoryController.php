<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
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

        return view('admin.categories.index', ['categories' => $categories, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.categories.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        Category::create($this->validatedCategory($request));

        return redirect()->route('admin.categories.index')->with('status', 'Category added.');
    }

    public function edit(Request $request, Category $category): View
    {
        abort_if($category->status === 'retired', 409);

        return view('admin.categories.form', ['category' => $category, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, Category $category): RedirectResponse
    {
        abort_if($category->status === 'retired', 409);
        $category->update($this->validatedCategory($request, $category));

        return redirect()->route('admin.categories.index')->with('status', 'Category updated.');
    }

    public function retire(Request $request, Category $category): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);

        $updated = Category::query()->whereKey($category->id)->where('status', 'active')->update([
            'status' => 'retired',
            'retired_at' => now(),
            'retired_by' => $request->attributes->get('admin_identity')['user']->id,
        ]);

        abort_if($updated === 0, 409);

        Log::info('Category retired.', [
            'category_id' => $category->id,
            'admin_id' => $request->attributes->get('admin_identity')['user']->id,
        ]);

        return redirect()->route('admin.categories.index')->with('status', 'Category retired.');
    }

    /** @return array{name: string} */
    private function validatedCategory(Request $request, ?Category $category = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('categories')->ignore($category?->id)],
        ]);
    }
}
