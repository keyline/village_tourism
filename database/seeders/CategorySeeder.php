<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Listing;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (Category::LISTING_TYPES as $name => $types) {
            Category::withTrashed()->firstOrCreate(['name' => $name], ['listing_types' => $types]);
        }

        Category::query()
            ->whereNotIn('name', Category::LISTING_NAMES)
            ->whereNotIn('id', Listing::query()->select('category_id'))
            ->delete();
    }
}
