<?php

namespace App\Http\Resources;

use App\Services\ContentModules;
use App\Services\Enquiries;
use App\Services\ListingDescription;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TouristListingResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $module = array_search($this->resource::class, ContentModules::MODELS, true);
        $location = $this->villages->first();
        $taluka = $module === 'accommodations' ? $this->taluka : null;
        $types = match ($module) {
            'tours', 'attractions', 'events' => $this->types ?? [],
            'accommodations' => $this->accommodationType ? [$this->accommodationType->name] : [],
            default => $this->offeringTypes->pluck('name')->all(),
        };
        $descriptions = app(ListingDescription::class);
        $storedDescription = (string) $this->resource->getAttribute('description');
        $description = $descriptions->plainText($storedDescription);
        $descriptionHtml = $descriptions->sanitize($storedDescription);
        $details = [];
        if ($module === 'tours' && $this->communities->isNotEmpty()) {
            $details['Communities'] = $this->communities->pluck('name')->join(', ');
        }
        if ($module === 'local-businesses') {
            $details['Product categories'] = $this->productCategories->pluck('name')->join(', ');
            $details['Contact person'] = $this->contact_person;
        }
        if ($module === 'accommodations') {
            $details['Taluka/Block'] = $taluka?->name;
        }
        if ($module === 'offerings') {
            $details['Location details'] = $this->location_text;
        }
        if ($module === 'events') {
            $details['When'] = $this->timeLabel();
        }

        $recipients = app(Enquiries::class)->recipients($this->resource);
        $contactNumbers = collect(match ($module) {
            'accommodations' => $this->contacts->pluck('number')->all(),
            'events', 'local-businesses' => $this->contact_number ? [$this->contact_number] : [],
            default => [],
        })->filter(fn (string $number): bool => trim($number) !== '');
        if ($contactNumbers->isEmpty()) {
            $contactNumbers = $recipients->pluck('phone');
        }

        $support = $request->attributes->get('public_support_contact');
        $contactNumbers = $contactNumbers->map(fn (?string $number): string => trim($number ?? ''))->filter()->unique()->values();
        if ($contactNumbers->isEmpty() && $support?->phone) {
            $contactNumbers->push($support->phone);
        }

        return [
            'id' => $this->id, 'module' => $module, 'name' => $this->name,
            'latitude' => $this->latitude === null ? null : (float) $this->latitude,
            'longitude' => $this->longitude === null ? null : (float) $this->longitude,
            'distance_km' => $this->when($this->resource->getAttribute('distance_km') !== null, fn (): float => round((float) $this->resource->getAttribute('distance_km'), 1)),
            'can_enquire' => true,
            'enquiry_handler' => $recipients->isEmpty() ? 'setu' : 'host',
            'short_description' => (string) $this->resource->getAttribute('short_description'),
            'description' => $description, 'description_html' => $descriptionHtml, 'types' => array_values($types),
            'communities' => $module === 'tours' ? $this->communities->pluck('name')->values()->all() : [],
            'state' => ['id' => $location?->state_id ?? $taluka?->state_id, 'name' => $location?->stateRecord?->name ?? $taluka?->state?->name ?? ''],
            'district' => ['id' => $location?->district_id ?? $taluka?->district_id, 'name' => $location?->districtRecord?->name ?? $taluka?->district?->name ?? ''],
            'villages' => $this->villages->map(fn ($village): array => [
                'id' => $village->id, 'name' => $village->name,
                'district' => $village->districtRecord?->name ?? '',
                'state' => $village->stateRecord?->name ?? '',
                'latitude' => $village->latitude === null ? null : (float) $village->latitude,
                'longitude' => $village->longitude === null ? null : (float) $village->longitude,
                'airports' => $village->relationLoaded('airports') ? $village->airports->pluck('name')->values()->all() : [],
                'rail_stations' => $village->relationLoaded('railStations') ? $village->railStations->pluck('name')->values()->all() : [],
            ])->all(),
            'details' => (object) array_filter($details, fn ($value): bool => $value !== null && $value !== ''),
            'contact_numbers' => $contactNumbers->map(fn (string $number): string => trim($number))->filter()->unique()->values()->all(),
            'email' => ($module === 'events' ? $this->email : null) ?: ($recipients->isEmpty() ? $support?->email : null),
            'website' => match ($module) {
                'events', 'local-businesses' => $this->website,
                'offerings' => $this->link,
                default => null,
            },
            'youtube_video_urls' => $this->youtube_video_urls ?? [],
            'photos' => $this->photos->map(function ($photo) use ($module): array {
                $path = parse_url(route('api.v1.tourist.listings.photo', ['module' => $module, 'content' => $this->id, 'photo' => $photo->id]), PHP_URL_PATH);

                return ['id' => $photo->id, 'description' => $photo->description ?? '', 'thumbnail_url' => $path, 'url' => $path.'?thumbnail=0'];
            })->all(),
        ];
    }
}
