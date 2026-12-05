<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class ListingPhotos
{
    public const MAXIMUM_BYTES = 5 * 1024 * 1024;

    public static function isStored(string $photo): bool
    {
        return preg_match('/\Alisting-photos\/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}\.(?:jpg|png|webp)\z/', $photo) === 1;
    }

    /**
     * @param  list<string|UploadedFile>  $photos
     * @param  list<string>  $existing
     * @param  list<string>  $written
     * @return list<string>
     */
    public function store(array $photos, array $existing, array &$written): array
    {
        $result = [];
        foreach ($photos as $index => $photo) {
            if ($photo instanceof UploadedFile) {
                $result[] = $this->upload($photo, $index, $written);
            } else {
                if (self::isStored($photo) && (! in_array($photo, $existing, true) || ! Storage::disk('local')->exists($photo))) {
                    throw ValidationException::withMessages(['photos.'.$index => 'This photo is unavailable. Please select it again.']);
                }
                $result[] = $photo;
            }
        }

        return $result;
    }

    /** @param list<string> $photos */
    public function discard(array $photos): void
    {
        foreach ($photos as $photo) {
            if (self::isStored($photo) && ! Storage::disk('local')->delete($photo)) {
                Log::warning('Could not clean up a listing photo.', ['photo_id' => basename($photo)]);
            }
        }
    }

    /** @param list<string> $written */
    private function upload(UploadedFile $file, int $index, array &$written): string
    {
        abort_unless(extension_loaded('gd'), 503, 'Photo uploads are temporarily unavailable. Please try again later.');
        $size = @getimagesize($file->getRealPath());
        if (! $size || $size[0] * $size[1] > 20000000) {
            throw ValidationException::withMessages(['photos.'.$index => 'Choose a valid photo under 20 megapixels.']);
        }
        $image = @imagecreatefromstring($file->getContent());
        if ($image === false) {
            throw ValidationException::withMessages(['photos.'.$index => 'This photo cannot be read. Choose another JPG, PNG or WebP image.']);
        }
        if (max($size[0], $size[1]) > 1600) {
            $scale = 1600 / max($size[0], $size[1]);
            $resized = imagescale($image, max(1, (int) round($size[0] * $scale)), max(1, (int) round($size[1] * $scale)));
            imagedestroy($image);
            if ($resized === false) {
                throw ValidationException::withMessages(['photos.'.$index => 'This photo could not be resized. Choose another image.']);
            }
            $image = $resized;
        }
        $extension = match ($size['mime']) {
            'image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp',
            default => throw ValidationException::withMessages(['photos.'.$index => 'Choose a JPG, PNG or WebP photo.']),
        };
        ob_start();
        try {
            imagealphablending($image, false);
            imagesavealpha($image, true);
            // Re-encoding strips metadata and appended content from untrusted uploads.
            $encoded = match ($extension) {
                'jpg' => imagejpeg($image, null, 85),
                'png' => imagepng($image, null, 6),
                'webp' => imagewebp($image, null, 85),
            };
            $bytes = ob_get_contents();
        } finally {
            ob_end_clean();
            imagedestroy($image);
        }
        if (! $encoded || ! is_string($bytes) || $bytes === '' || strlen($bytes) > self::MAXIMUM_BYTES) {
            throw ValidationException::withMessages(['photos.'.$index => 'This photo could not be prepared within 5 MB. Choose a smaller image.']);
        }
        $path = 'listing-photos/'.Str::uuid().'.'.$extension;
        $written[] = $path;
        abort_unless(Storage::disk('local')->put($path, $bytes, ['visibility' => 'private']), 503, 'Could not save your photos. Please try again.');

        return $path;
    }
}
