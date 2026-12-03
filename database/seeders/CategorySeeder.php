<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (['Dance', 'Music', 'Handicrafts', 'Food', 'Homestay', 'Guiding'] as $name) {
            Category::query()->firstOrCreate(['name' => $name]);
        }
    }
}
