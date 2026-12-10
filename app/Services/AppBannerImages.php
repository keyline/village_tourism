<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AppBannerImages
{
    public function store(UploadedFile $file): string
    {
        $source = $file->getRealPath();
        $dimensions = @getimagesize($source);
        $mime = $dimensions['mime'] ?? null;
        if (! $dimensions || $dimensions[0] * $dimensions[1] > 40000000 || ! in_array($mime, ['image/jpeg', 'image/png', 'image/webp'], true)) {
            throw ValidationException::withMessages(['image' => 'Choose a valid JPG, PNG or WebP image of at most 40 megapixels.']);
        }
        $image = match ($mime) {
            'image/jpeg' => @imagecreatefromjpeg($source),
            'image/png' => @imagecreatefrompng($source),
            'image/webp' => @imagecreatefromwebp($source),
        };
        if (! $image) {
            throw ValidationException::withMessages(['image' => 'This image could not be opened. Choose another image.']);
        }
        $scale = min(1600 / max($dimensions[0], $dimensions[1]), 1);
        $output = imagecreatetruecolor(max(1, (int) round($dimensions[0] * $scale)), max(1, (int) round($dimensions[1] * $scale)));
        imagefill($output, 0, 0, imagecolorallocate($output, 255, 255, 255));
        imagecopyresampled($output, $image, 0, 0, 0, 0, imagesx($output), imagesy($output), $dimensions[0], $dimensions[1]);
        imagedestroy($image);
        ob_start();
        imagejpeg($output, null, 85);
        $bytes = ob_get_clean();
        imagedestroy($output);
        $path = 'app-banners/'.Str::uuid().'.jpg';
        if (! Storage::disk('local')->put($path, $bytes)) {
            throw ValidationException::withMessages(['image' => 'The banner image could not be saved. Please try again.']);
        }

        return $path;
    }
}
