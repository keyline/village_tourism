<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\View\View;

class CategoryController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $categories = Category::query()
            ->whereIn('name', Category::LISTING_NAMES)
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.categories.index', ['categories' => $categories, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        abort(404);
    }

    public function store(Request $request): RedirectResponse
    {
        abort(404);
    }

    public function edit(Request $request, Category $category): View
    {
        abort(404);
    }

    public function update(Request $request, Category $category): RedirectResponse
    {
        abort(404);
    }

    public function retire(Request $request, Category $category): RedirectResponse
    {
        abort_unless(in_array($category->name, Category::LISTING_NAMES, true), 404);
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

    public function enable(Request $request, Category $category): RedirectResponse
    {
        abort_unless(in_array($category->name, Category::LISTING_NAMES, true), 404);
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = Category::query()->whereKey($category->id)->where('status', 'retired')->update([
            'status' => 'active', 'retired_at' => null, 'retired_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Category enabled.', ['category_id' => $category->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.categories.index')->with('status', 'Category enabled.');
    }
}
