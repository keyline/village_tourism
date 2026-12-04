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
        foreach (Category::LISTING_NAMES as $name) {
            Category::query()->firstOrCreate(['name' => $name]);
        }

        Category::query()
            ->whereNotIn('name', Category::LISTING_NAMES)
            ->whereNotIn('id', Listing::query()->select('category_id'))
            ->delete();
    }
}
