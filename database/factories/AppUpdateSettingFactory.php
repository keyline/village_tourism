<?php

namespace Database\Factories;

use App\Models\AppUpdateSetting;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<AppUpdateSetting> */
class AppUpdateSettingFactory extends Factory
{
    public function definition(): array
    {
        return [
            'android_minimum_version' => null,
            'ios_minimum_version' => null,
            'android_store_url' => null,
            'ios_store_url' => null,
        ];
    }
}
