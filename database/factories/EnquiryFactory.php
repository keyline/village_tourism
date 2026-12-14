<?php

namespace Database\Factories;

use App\Models\Enquiry;
use App\Models\TouristProfile;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Enquiry> */
class EnquiryFactory extends Factory
{
    public function definition(): array
    {
        return [
            'tourist_profile_id' => function (): int {
                $user = User::factory()->create(['role' => 'tourist']);

                return TouristProfile::query()->forceCreate(['user_id' => $user->id, 'phone' => '', 'address' => '', 'created_by' => $user->id])->id;
            },
            'request_key' => bin2hex(random_bytes(16)),
            'module' => 'tours', 'content_id' => 1,
            'listing_name' => 'Village craft trail', 'listing_location' => 'Koraput, Odisha',
            'name' => fake()->name(), 'email' => fake()->safeEmail(), 'phone' => null,
            'message' => 'Could you share more details about this experience?', 'status' => 'pending',
        ];
    }
}
