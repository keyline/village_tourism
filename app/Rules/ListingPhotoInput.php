<?php

namespace App\Rules;

use App\Models\Listing;
use App\Services\ListingPhotos;
use Closure;
use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Validator;

class ListingPhotoInput implements ValidationRule
{
    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if ($value instanceof UploadedFile) {
            $validator = Validator::make(['photo' => $value], ['photo' => [
                'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120',
                'dimensions:max_width=10000,max_height=10000',
            ]]);
            if ($validator->fails()) {
                $fail('Choose a valid JPG, PNG or WebP photo, up to 5 MB and under 20 megapixels.');
            }
        } elseif (! is_string($value) || (! in_array($value, Listing::SAMPLE_PHOTOS, true) && ! ListingPhotos::isStored($value))) {
            $fail('Select a photo from your device or keep an existing listing photo.');
        }
    }
}
