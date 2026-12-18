<?php

namespace Database\Seeders;

use App\Models\Headquarter;
use App\Models\State;
use Illuminate\Database\Seeder;

class HeadquarterSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $stateId = State::query()->where('name', 'Odisha')->value('id');

        foreach (['Koraput', 'Jeypore', 'Baripada'] as $name) {
            Headquarter::query()->firstOrCreate(['state_id' => $stateId, 'name' => $name]);
        }
    }
}
