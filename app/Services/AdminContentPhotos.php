<?php

namespace App\Services;

use App\Models\Accommodation;
use App\Models\Attraction;
use App\Models\Event;
use App\Models\LocalBusiness;
use App\Models\Offering;
use App\Models\Tour;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AdminContentPhotos
{
    private const MAX_STORED_BYTES = 200 * 1024;

    private array $writtenPaths = [];

    public function validate(Request $request, Tour|Attraction|Event|Accommodation|Offering|LocalBusiness|null $record = null): array
    {
        $data = $request->validate([
            'photos' => ['sometimes', 'array', 'list', 'max:10'],
            'photos.*' => ['required', 'array:file,description'],
            'photos.*.file' => ['required', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'extensions:jpg,jpeg,png,webp', 'max:40960'],
            'photos.*.description' => ['nullable', 'string', 'max:200'],
            'remove_photo_ids' => ['sometimes', 'array', 'list'],
            'remove_photo_ids.*' => ['required', 'integer', 'distinct'],
            'existing_photo_descriptions' => ['sometimes', 'array'],
            'existing_photo_descriptions.*' => ['nullable', 'string', 'max:200'],
        ]);
        if ($record === null && (! empty($data['remove_photo_ids']) || ! empty($data['existing_photo_descriptions']))) {
            throw ValidationException::withMessages(['photos' => 'Existing photos can only be edited on a saved record.']);
        }
        if ($record !== null) {
            $ids = $record->photos()->pluck('id')->map(fn ($id): string => (string) $id)->all();
            $requested = array_merge(array_map('strval', $data['remove_photo_ids'] ?? []), array_keys($data['existing_photo_descriptions'] ?? []));
            if (array_diff($requested, $ids) !== []) {
                throw ValidationException::withMessages(['photos' => 'A selected photo does not belong to this record.']);
            }
            if (count($ids) - count($data['remove_photo_ids'] ?? []) + count($data['photos'] ?? []) > 10) {
                throw ValidationException::withMessages(['photos' => 'A record can have at most 10 photos.']);
            }
        }

        return $data;
    }

    public function save(Tour|Attraction|Event|Accommodation|Offering|LocalBusiness $record, array $data): void
    {
        $disk = Storage::disk('local');
        $newPaths = [];
        try {
            foreach ($data['photos'] ?? [] as $photo) {
                $file = $photo['file'];
                $sourcePath = $file->getRealPath();
                $dimensions = @getimagesize($sourcePath);
                $mimeType = $dimensions['mime'] ?? null;
                if (! $dimensions || $dimensions[0] * $dimensions[1] > 40000000 || ! in_array($mimeType, ['image/jpeg', 'image/png', 'image/webp'], true)) {
                    throw ValidationException::withMessages(['photos' => 'A photo is invalid or exceeds 40 megapixels.']);
                }
                $image = match ($mimeType) {
                    'image/jpeg' => @imagecreatefromjpeg($sourcePath),
                    'image/png' => @imagecreatefrompng($sourcePath),
                    'image/webp' => @imagecreatefromwebp($sourcePath),
                };
                if (! $image) {
                    throw ValidationException::withMessages(['photos' => 'A photo could not be decoded.']);
                }
                $compressedBytes = $this->compress($image, $dimensions[0], $dimensions[1]);
                $size = min(360 / max($dimensions[0], $dimensions[1]), 1);
                $thumbnail = imagescale($image, max(1, (int) round($dimensions[0] * $size)), max(1, (int) round($dimensions[1] * $size)));
                imagedestroy($image);
                if (! $thumbnail) {
                    throw ValidationException::withMessages(['photos' => 'A photo thumbnail could not be created.']);
                }
                $thumbnailBytes = $this->compress($thumbnail, imagesx($thumbnail), imagesy($thumbnail));
                imagedestroy($thumbnail);
                $folder = match (true) {
                    $record instanceof Tour => 'tour',
                    $record instanceof Attraction => 'attraction',
                    $record instanceof Event => 'event',
                    $record instanceof Accommodation => 'accommodation',
                    $record instanceof Offering => 'offering',
                    $record instanceof LocalBusiness => 'local-business',
                }.'/'.$record->id.'/'.Str::uuid();
                $path = $folder.'.jpg';
                $thumbnailPath = $folder.'-thumbnail.jpg';
                $newPaths[] = $path;
                $newPaths[] = $thumbnailPath;
                $this->writtenPaths[] = $path;
                $this->writtenPaths[] = $thumbnailPath;
                if (! $disk->put($path, $compressedBytes) || ! $disk->put($thumbnailPath, $thumbnailBytes)) {
                    throw ValidationException::withMessages(['photos' => 'A photo could not be stored.']);
                }
                $record->photos()->create(['path' => $path, 'thumbnail_path' => $thumbnailPath, 'mime_type' => 'image/jpeg', 'description' => $photo['description'] ?? null]);
            }
        } catch (\Throwable $exception) {
            $disk->delete($newPaths);
            throw $exception;
        }
    }

    private function compress(\GdImage $source, int $width, int $height): string
    {
        $scale = min(2400 / max($width, $height), 1);
        $targetWidth = max(1, (int) round($width * $scale));
        $targetHeight = max(1, (int) round($height * $scale));
        $canvas = imagecreatetruecolor($targetWidth, $targetHeight);
        if (! $canvas) {
            throw ValidationException::withMessages(['photos' => 'A photo could not be compressed.']);
        }
        imagefill($canvas, 0, 0, imagecolorallocate($canvas, 255, 255, 255));
        if (! imagecopyresampled($canvas, $source, 0, 0, 0, 0, $targetWidth, $targetHeight, $width, $height)) {
            imagedestroy($canvas);
            throw ValidationException::withMessages(['photos' => 'A photo could not be compressed.']);
        }
        while (true) {
            foreach ([85, 75, 65, 55, 45, 35] as $quality) {
                ob_start();
                $encoded = imagejpeg($canvas, null, $quality);
                $bytes = ob_get_clean();
                if ($encoded && is_string($bytes) && strlen($bytes) <= self::MAX_STORED_BYTES) {
                    imagedestroy($canvas);

                    return $bytes;
                }
            }
            $nextWidth = max(1, (int) floor(imagesx($canvas) * 0.8));
            $nextHeight = max(1, (int) floor(imagesy($canvas) * 0.8));
            if ($nextWidth === imagesx($canvas) && $nextHeight === imagesy($canvas)) {
                imagedestroy($canvas);
                throw ValidationException::withMessages(['photos' => 'A photo could not be compressed to 200 KB.']);
            }
            $smaller = imagescale($canvas, $nextWidth, $nextHeight);
            imagedestroy($canvas);
            if (! $smaller) {
                throw ValidationException::withMessages(['photos' => 'A photo could not be compressed.']);
            }
            $canvas = $smaller;
        }
    }

    public function cleanup(): void
    {
        Storage::disk('local')->delete($this->writtenPaths);
        $this->writtenPaths = [];
    }

    public function updateExisting(Tour|Attraction|Event|Accommodation|Offering|LocalBusiness $record, array $data): array
    {
        $removed = [];
        foreach ($record->photos as $photo) {
            if (in_array($photo->id, $data['remove_photo_ids'] ?? [], false)) {
                $removed[] = $photo->path;
                $removed[] = $photo->thumbnail_path;
                $photo->delete();
            } elseif (array_key_exists($photo->id, $data['existing_photo_descriptions'] ?? [])) {
                $photo->update(['description' => $data['existing_photo_descriptions'][$photo->id]]);
            }
        }

        return $removed;
    }
}
