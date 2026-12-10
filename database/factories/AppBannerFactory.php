<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class AppBannerFactory extends Factory
{
    /** @return array<string, mixed> */
    public function definition(): array
    {
        return [
            'eyebrow' => 'EXPLORE VILLAGE LIFE',
            'title' => 'Stories from our villages',
            'tagline' => 'Meet local people and discover their traditions.',
            'button_text' => 'Discover villages',
            'destination' => 'villages',
            'image_path' => 'app-banners/test.jpg',
            'status' => 'active',
            'sort_order' => 0,
        ];
    }
}
