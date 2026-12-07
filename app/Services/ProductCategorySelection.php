<?php

namespace App\Services;

use App\Models\ProductCategory;
use Illuminate\Validation\ValidationException;

class ProductCategorySelection
{
    /** @param list<int|string> $selectedIds
     * @return list<int>
     */
    public function ids(array $selectedIds, ?string $newName): array
    {
        $ids = array_map('intval', $selectedIds);
        if ($newName !== null && trim($newName) !== '') {
            $name = trim($newName);
            $category = ProductCategory::query()->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])->first();
            if ($category && $category->status !== 'active') {
                throw ValidationException::withMessages(['new_product_category_name' => 'This product category is inactive. Activate it in Master first.']);
            }
            $ids[] = ($category ?? ProductCategory::query()->firstOrCreate(['name' => $name]))->id;
        }

        return array_values(array_unique($ids));
    }
}
