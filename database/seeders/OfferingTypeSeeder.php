<?php

namespace Database\Seeders;

use App\Models\OfferingType;
use Illuminate\Database\Seeder;

class OfferingTypeSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (['Handloom', 'Textile', 'Wood craft', 'Terracotta', 'Pottery', 'Bamboo', 'Grass craft', 'Natural fibre', 'Jewellery', 'Performing arts', 'Natural fibre craft', 'Basketry', 'Mats', 'Metal craft', 'Dokra casting', 'Dance', 'Music'] as $name) {
            OfferingType::query()->firstOrCreate(['name' => $name]);
        }
    }
}
