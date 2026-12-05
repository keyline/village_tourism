<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Services\CategoryAdministration;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;

class CategoryManagementController extends Controller
{
    public function disable(Request $request, Category $category, CategoryAdministration $administration): RedirectResponse
    {
        $this->validateAction($request);
        $administration->setActive($category, false, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.categories.index')->with('status', 'Category disabled.');
    }

    public function enable(Request $request, Category $category, CategoryAdministration $administration): RedirectResponse
    {
        $this->validateAction($request);
        $administration->setActive($category, true, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.categories.index')->with('status', 'Category enabled.');
    }

    public function destroy(Request $request, Category $category, CategoryAdministration $administration): RedirectResponse
    {
        $this->validateAction($request);
        $administration->remove($category, $request->attributes->get('admin_identity')['user']);

        return redirect()->route('admin.categories.index')->with('status', 'Category removed. Existing listings have been preserved.');
    }

    private function validateAction(Request $request): void
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
    }
}
