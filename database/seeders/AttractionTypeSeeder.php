<?php

namespace Database\Seeders;

use App\Models\AttractionType;
use Illuminate\Database\Seeder;

class AttractionTypeSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (AttractionType::DEFAULT_NAMES as $name) {
            AttractionType::query()->firstOrCreate(['name' => $name]);
        }
    }
}
