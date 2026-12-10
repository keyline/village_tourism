<?php

namespace App\Http\Resources;

use App\Services\ContentModules;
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
        $description = (string) $this->resource->getAttribute('description');
        if ($module === 'local-businesses') {
            $description = trim(html_entity_decode(strip_tags(str_replace(['</p>', '<br>', '<br/>', '<br />'], "\n", $description)), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
        }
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

        return [
            'id' => $this->id, 'module' => $module, 'name' => $this->name,
            'short_description' => (string) $this->resource->getAttribute('short_description'),
            'description' => $description, 'types' => array_values($types),
            'state' => ['id' => $location?->state_id ?? $taluka?->state_id, 'name' => $location?->stateRecord?->name ?? $taluka?->state?->name ?? ''],
            'district' => ['id' => $location?->district_id ?? $taluka?->district_id, 'name' => $location?->districtRecord?->name ?? $taluka?->district?->name ?? ''],
            'villages' => $this->villages->map(fn ($village): array => ['id' => $village->id, 'name' => $village->name])->all(),
            'details' => (object) array_filter($details, fn ($value): bool => $value !== null && $value !== ''),
            'contact_numbers' => match ($module) {
                'accommodations' => $this->contacts->pluck('number')->all(),
                'events', 'local-businesses' => $this->contact_number ? [$this->contact_number] : [],
                default => [],
            },
            'email' => $module === 'events' ? $this->email : null,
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
