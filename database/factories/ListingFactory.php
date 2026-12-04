<?php

namespace Database\Factories;

use App\Models\Category;
use App\Models\Listing;
use App\Models\VillagerProfile;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Listing> */
class ListingFactory extends Factory
{
    /** @return array<string, mixed> */
    public function definition(): array
    {
        return [
            'villager_profile_id' => VillagerProfile::factory()->state(['approval_status' => 'approved']),
            'village_id' => fn (array $attributes): int => VillagerProfile::findOrFail($attributes['villager_profile_id'])->village_id,
            'category_id' => Category::factory(), 'type' => 'product',
            'title' => 'Handmade village artwork', 'description' => 'Handmade artwork created by our local village artists.',
            'price' => 250, 'price_unit' => 'piece', 'photos' => ['assets/images/craft.jpg'],
            'status' => 'pending', 'submission_version' => 1, 'submitted_at' => now(),
        ];
    }
}
