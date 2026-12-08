<?php

namespace Database\Factories;

use App\Models\Announcement;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Announcement>
 */
class AnnouncementFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'title' => fake()->sentence(4),
            'message' => fake()->paragraph(),
            'priority' => 'normal',
            'target_audiences' => ['all_users'],
            'sending_type' => 'send_now',
            'starts_at' => now(),
            'expires_at' => now()->addDay(),
            'created_by' => User::factory(),
        ];
    }
}
