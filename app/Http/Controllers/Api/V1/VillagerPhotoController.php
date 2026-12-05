<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Listing;
use App\Services\ListingPhotos;
use App\Services\VillagerListings;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class VillagerPhotoController extends Controller
{
    public function show(Request $request, string $photo, VillagerListings $listings): StreamedResponse
    {
        $owner = $listings->owner($request);
        $reference = 'listing-photos/'.$photo;
        abort_unless(ListingPhotos::isStored($reference), 404);
        abort_unless(Listing::query()->where('villager_profile_id', $owner->id)->whereJsonContains('photos', $reference)->exists(), 404);
        abort_unless(Storage::disk('local')->exists($reference), 404);

        return Storage::disk('local')->response($reference, $photo, [
            'Cache-Control' => 'private, no-store',
            'X-Content-Type-Options' => 'nosniff',
            'Content-Security-Policy' => "default-src 'none'; sandbox",
        ]);
    }
}
