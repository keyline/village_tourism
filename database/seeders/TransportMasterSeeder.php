<?php

namespace Database\Seeders;

use App\Models\Airport;
use App\Models\RailStation;
use Illuminate\Database\Seeder;

class TransportMasterSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (['Jeypore Airport', 'Visakhapatnam Airport', 'Jagdalpur Airport', 'Biju Patnaik International Airport', 'Netaji Subhas Chandra Bose International Airport'] as $name) {
            Airport::query()->firstOrCreate(['name' => $name]);
        }

        foreach (['Koraput Junction', 'Jeypore Railway Station', 'Kotpad Road Railway Station', 'Baripada Railway Station', 'Baleshwar Railway Station'] as $name) {
            RailStation::query()->firstOrCreate(['name' => $name]);
        }
    }
}
