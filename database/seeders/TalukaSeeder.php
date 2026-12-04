<?php

namespace Database\Seeders;

use App\Models\District;
use App\Models\Taluka;
use Illuminate\Database\Seeder;

class TalukaSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach ([
            'Koraput' => ['Kotpad', 'Kundra', 'Lamtaput', 'Laxmipur', 'Dasmantpur', 'Baipariguda'],
            'Mayurbhanj' => ['Baripada', 'Suliapada', 'Kusumi'],
        ] as $districtName => $talukaNames) {
            $district = District::query()->whereHas('state', fn ($query) => $query->where('name', 'Odisha'))
                ->where('name', $districtName)->firstOrFail();

            foreach ($talukaNames as $name) {
                Taluka::query()->firstOrCreate([
                    'state_id' => $district->state_id,
                    'district_id' => $district->id,
                    'name' => $name,
                ]);
            }
        }
    }
}
