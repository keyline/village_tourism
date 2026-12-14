<?php

namespace Database\Seeders;

use App\Models\AppContactSetting;
use Illuminate\Database\Seeder;

class AppContactSettingSeeder extends Seeder
{
    public function run(): void
    {
        AppContactSetting::query()->firstOrCreate(['id' => 1], ['name' => 'SETU team']);
    }
}
