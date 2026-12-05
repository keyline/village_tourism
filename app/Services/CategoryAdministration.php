<?php

namespace App\Services;

use App\Models\Category;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class CategoryAdministration
{
    /** @param array{name: string, listing_types: list<string>} $data */
    public function update(Category $category, array $data, User $admin): void
    {
        DB::transaction(function () use ($category, $data, $admin): void {
            $record = $this->lock($category);
            $previousTypes = $record->listing_types;
            $record->update($data);
            Log::info('Category updated.', ['category_id' => $record->id, 'previous_listing_types' => $previousTypes,
                'listing_types' => $record->listing_types, 'admin_id' => $admin->id]);
        }, 3);
    }

    public function setActive(Category $category, bool $active, User $admin): void
    {
        DB::transaction(function () use ($category, $active, $admin): void {
            $record = $this->lock($category);
            abort_unless($record->status === ($active ? 'retired' : 'active'), 409, 'This category has changed. Reload the page.');
            $record->forceFill([
                'status' => $active ? 'active' : 'retired',
                ...($active ? [] : ['retired_at' => now(), 'retired_by' => $admin->id]),
            ])->save();
            $this->audit($active ? 'enabled' : 'disabled', $record, $admin);
        }, 3);
    }

    public function remove(Category $category, User $admin): void
    {
        DB::transaction(function () use ($category, $admin): void {
            $record = $this->lock($category);
            $record->forceFill(['removed_by' => $admin->id])->save();
            $record->delete();
            $this->audit('removed', $record, $admin);
        }, 3);
    }

    private function lock(Category $category): Category
    {
        return Category::query()->whereKey($category->id)->lockForUpdate()->firstOrFail();
    }

    private function audit(string $action, Category $category, User $admin): void
    {
        Log::info('Category '.$action.'.', ['category_id' => $category->id, 'admin_id' => $admin->id]);
    }
}
