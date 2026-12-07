<?php

namespace Database\Seeders;

use App\Models\TourType;
use Illuminate\Database\Seeder;

class TourTypeSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (['Cultural', 'Natural', 'Craft'] as $name) {
            TourType::query()->firstOrCreate(['name' => $name]);
        }
    }
}
