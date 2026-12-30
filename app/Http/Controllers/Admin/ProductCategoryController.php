<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\ProductCategory;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class ProductCategoryController extends Controller
{
    public function index(Request $request): View
    {
        $search = trim($request->string('search')->toString());
        $types = ProductCategory::query()
            ->when($search !== '', fn ($query) => $query->where('name', 'like', "%{$search}%"))
            ->orderBy('name')->orderBy('id')->paginate(15)->withQueryString();

        return view('admin.product-categories.index', ['types' => $types, 'search' => $search, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function create(Request $request): View
    {
        return view('admin.product-categories.form', ['admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function store(Request $request): RedirectResponse
    {
        ProductCategory::create($this->validatedType($request));

        return redirect()->route('admin.product-categories.index')->with('status', 'Product/Service Category added.');
    }

    public function edit(Request $request, ProductCategory $productCategory): View
    {
        abort_if($productCategory->status !== 'active', 409);

        return view('admin.product-categories.form', ['type' => $productCategory, 'admin' => $request->attributes->get('admin_identity')['user']]);
    }

    public function update(Request $request, ProductCategory $productCategory): RedirectResponse
    {
        abort_if($productCategory->status !== 'active', 409);
        $productCategory->update($this->validatedType($request, $productCategory));

        return redirect()->route('admin.product-categories.index')->with('status', 'Product/Service Category updated.');
    }

    public function disable(Request $request, ProductCategory $productCategory): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = ProductCategory::query()->whereKey($productCategory->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Product category disabled.', ['product_category_id' => $productCategory->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.product-categories.index')->with('status', 'Product/Service Category disabled.');
    }

    public function enable(Request $request, ProductCategory $productCategory): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = ProductCategory::query()->whereKey($productCategory->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('Product category enabled.', ['product_category_id' => $productCategory->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.product-categories.index')->with('status', 'Product/Service Category enabled.');
    }

    /** @return array{name: string} */
    private function validatedType(Request $request, ?ProductCategory $productCategory = null): array
    {
        abort_if(array_diff(array_keys($request->except(['_token', '_method'])), ['name']) !== [], 422);

        return $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u', Rule::unique('product_categories')->ignore($productCategory?->id)],
        ]);
    }
}
