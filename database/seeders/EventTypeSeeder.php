<?php

namespace Database\Seeders;

use App\Models\EventType;
use Illuminate\Database\Seeder;

class EventTypeSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (EventType::DEFAULT_NAMES as $name) {
            EventType::query()->firstOrCreate(['name' => $name]);
        }
    }
}
