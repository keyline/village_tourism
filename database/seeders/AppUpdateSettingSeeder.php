<?php

namespace Database\Seeders;

use App\Models\AppUpdateSetting;
use Illuminate\Database\Seeder;

class AppUpdateSettingSeeder extends Seeder
{
    public function run(): void
    {
        AppUpdateSetting::query()->firstOrCreate(['id' => 1]);
    }
}
