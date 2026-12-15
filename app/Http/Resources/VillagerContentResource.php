<?php

namespace App\Http\Resources;

use App\Services\ContentModules;
use App\Services\ListingDescription;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VillagerContentResource extends JsonResource
{
    public bool $includePreview = false;

    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $module = array_search($this->resource::class, ContentModules::MODELS, true);
        $values = $this->resource->only($this->resource->getFillable());
        $values['youtube_video_urls'] ??= [];
        unset($values['category_id']);
        foreach (['from_date', 'to_date'] as $date) {
            if (isset($values[$date])) {
                $values[$date] = $this->resource->getAttribute($date)->format('Y-m-d');
            }
        }
        $descriptions = app(ListingDescription::class);
        $descriptionHtml = $descriptions->sanitize($values['description'] ?? '');
        if (array_key_exists('description', $values)) {
            $values['description'] = $descriptions->plainText($values['description']);
        }
        $location = $module === 'accommodations' ? $this->taluka : $this->villages->first();
        $values['state_id'] = $location?->state_id;
        $values['district_id'] = $location?->district_id;
        $values['village_ids'] = $this->villages->modelKeys();
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $values['offering_type_ids'] = $this->offeringTypes->modelKeys();
        }
        if ($module === 'tours') {
            $values['community_ids'] = $this->communities->modelKeys();
        }
        if ($module === 'local-businesses') {
            $values['product_category_ids'] = $this->productCategories->modelKeys();
        }
        if ($module === 'accommodations') {
            $values['contact_numbers'] = $this->contacts->pluck('number')->all();
        }

        $displayValues = [
            'state_id' => $module === 'accommodations' ? ($location?->state?->name ?? '') : ($location?->stateRecord?->name ?? $location?->state ?? ''),
            'district_id' => $module === 'accommodations' ? ($location?->district?->name ?? '') : ($location?->districtRecord?->name ?? $location?->district ?? ''),
            'village_ids' => $this->villages->pluck('name')->join(', '),
        ];
        if ($module === 'tours') {
            $displayValues['community_ids'] = $this->communities->pluck('name')->join(', ');
        }
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $displayValues['offering_type_ids'] = $this->offeringTypes->pluck('name')->join(', ');
        }
        if ($module === 'local-businesses') {
            $displayValues['product_category_ids'] = $this->productCategories->pluck('name')->join(', ');
        }
        if ($module === 'accommodations') {
            $displayValues['taluka_id'] = $this->taluka?->name ?? '';
            $displayValues['accommodation_type_id'] = $this->accommodationType?->name ?? '';
        }

        return ['id' => $this->id, 'module' => $module, 'name' => $this->name,
            'status' => $this->status, 'version' => $this->version,
            'updated_at' => $this->updated_at->toISOString(), 'values' => $values, 'display_values' => $displayValues,
            'description_html' => $descriptionHtml,
            'preview' => $this->when($this->includePreview, function () use ($request): array {
                $preview = (new TouristListingResource($this->resource))->resolve($request);
                $preview['photos'] = [];
                $preview['can_enquire'] = false;

                return $preview;
            }),
            'photos' => $this->photos->map(fn ($photo): array => ['id' => $photo->id, 'description' => $photo->description])->all()];
    }
}
