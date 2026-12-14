<?php

namespace Database\Factories;

use App\Models\AppContactSetting;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<AppContactSetting> */
class AppContactSettingFactory extends Factory
{
    public function definition(): array
    {
        return ['name' => 'SETU team', 'email' => 'support@example.test', 'phone' => '+91 9876543210'];
    }
}
