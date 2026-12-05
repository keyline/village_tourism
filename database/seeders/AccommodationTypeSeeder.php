<?php

namespace Database\Seeders;

use App\Models\AccommodationType;
use Illuminate\Database\Seeder;

class AccommodationTypeSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (['Hotel', 'Homestay', 'Guest House', 'Resort', 'Lodge', 'Farm Stay'] as $name) {
            AccommodationType::query()->firstOrCreate(['name' => $name]);
        }
    }
}
