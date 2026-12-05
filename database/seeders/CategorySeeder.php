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
        foreach ([
            'Dance' => ['event', 'service'], 'Music' => ['event', 'service'],
            'Handicrafts' => ['event', 'product'], 'Food' => ['event', 'product', 'service'],
            'Homestay' => ['accommodation'], 'Guiding' => ['service'],
        ] as $name => $types) {
            Category::withTrashed()->firstOrCreate(['name' => $name], ['listing_types' => $types]);
        }
    }
}
