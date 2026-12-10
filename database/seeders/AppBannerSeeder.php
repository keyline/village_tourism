<?php

namespace Database\Seeders;

use App\Models\AppBanner;
use App\Services\AppBannerImages;
use Illuminate\Database\Seeder;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class AppBannerSeeder extends Seeder
{
    public function run(): void
    {
        if (AppBanner::query()->exists()) {
            return;
        }
        $paths = [];
        try {
            DB::transaction(function () use (&$paths): void {
                foreach ([
                    ['village.jpg', 'CLOSER TO THE ROOTS', "Small villages.\nBig discoveries.", 'Slow down. Discover a different side of travel.', 'Discover villages', 'villages'],
                    ['craft.jpg', 'MADE BY HAND', "Local makers.\nLasting memories.", 'Explore crafts and skills shared by local people.', 'Explore local offerings', 'offerings'],
                ] as $index => [$image, $eyebrow, $title, $tagline, $buttonText, $destination]) {
                    $path = app(AppBannerImages::class)->store(new UploadedFile(resource_path('images/app-banners/'.$image), $image, 'image/jpeg', null, true));
                    $paths[] = $path;
                    AppBanner::create(['eyebrow' => $eyebrow, 'title' => $title, 'tagline' => $tagline, 'button_text' => $buttonText, 'destination' => $destination, 'image_path' => $path, 'sort_order' => $index + 1, 'status' => 'active']);
                }
            });
        } catch (\Throwable $exception) {
            Storage::disk('local')->delete($paths);
            throw $exception;
        }
    }
}
