<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Accommodation;
use App\Models\AccommodationPhoto;
use App\Models\Attraction;
use App\Models\AttractionPhoto;
use App\Models\Event;
use App\Models\EventPhoto;
use App\Models\LocalBusiness;
use App\Models\LocalBusinessPhoto;
use App\Models\Offering;
use App\Models\OfferingPhoto;
use App\Models\Tour;
use App\Models\TourPhoto;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ContentPhotoController extends Controller
{
    public function tour(Tour $tour, TourPhoto $photo, string $size): StreamedResponse
    {
        abort_unless($photo->tour_id === $tour->id, 404);

        return $this->serve($photo, $size);
    }

    public function attraction(Attraction $attraction, AttractionPhoto $photo, string $size): StreamedResponse
    {
        abort_unless($photo->attraction_id === $attraction->id, 404);

        return $this->serve($photo, $size);
    }

    public function event(Event $event, EventPhoto $photo, string $size): StreamedResponse
    {
        abort_unless($photo->event_id === $event->id, 404);

        return $this->serve($photo, $size);
    }

    public function accommodation(Accommodation $accommodation, AccommodationPhoto $photo, string $size): StreamedResponse
    {
        abort_unless($photo->accommodation_id === $accommodation->id, 404);

        return $this->serve($photo, $size);
    }

    public function offering(Offering $offering, OfferingPhoto $photo, string $size): StreamedResponse
    {
        abort_unless($photo->offering_id === $offering->id, 404);

        return $this->serve($photo, $size);
    }

    public function localBusiness(LocalBusiness $localBusiness, LocalBusinessPhoto $photo, string $size): StreamedResponse
    {
        abort_unless($photo->local_business_id === $localBusiness->id, 404);

        return $this->serve($photo, $size);
    }

    private function serve(TourPhoto|AttractionPhoto|EventPhoto|AccommodationPhoto|OfferingPhoto|LocalBusinessPhoto $photo, string $size): StreamedResponse
    {
        abort_unless(in_array($size, ['original', 'thumbnail'], true), 404);
        $path = $size === 'original' ? $photo->path : $photo->thumbnail_path;
        abort_unless(Storage::disk('local')->exists($path), 404);

        return response()->stream(function () use ($path): void {
            $stream = Storage::disk('local')->readStream($path);
            if ($stream !== false) {
                fpassthru($stream);
                fclose($stream);
            }
        }, 200, [
            'Content-Type' => $size === 'original' ? $photo->mime_type : 'image/jpeg',
            'Content-Disposition' => 'inline',
            'Cache-Control' => 'private, no-store',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
