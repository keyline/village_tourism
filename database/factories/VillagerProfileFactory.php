<?php

namespace Database\Factories;

use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<VillagerProfile>
 */
class VillagerProfileFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->state(['role' => 'villager']),
            'village_id' => Village::factory(),
            'address' => fake()->streetAddress(),
            'phone' => fake()->numerify('9#########'),
        ];
    }
}
