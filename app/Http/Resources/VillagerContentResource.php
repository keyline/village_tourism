<?php

namespace App\Http\Resources;

use App\Services\ContentModules;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VillagerContentResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $module = array_search($this->resource::class, ContentModules::MODELS, true);
        $values = $this->resource->only($this->resource->getFillable());
        $values['youtube_video_urls'] ??= [];
        if (in_array($module, ['tours', 'events', 'offerings'], true)) {
            unset($values['category_id']);
        }
        foreach (['from_date', 'to_date'] as $date) {
            if (isset($values[$date])) {
                $values[$date] = $this->resource->getAttribute($date)->format('Y-m-d');
            }
        }
        if ($module === 'local-businesses') {
            $values['description'] = trim(html_entity_decode(strip_tags(str_replace(['</p>', '<br>', '<br/>', '<br />'], "\n", $values['description'])), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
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

        return ['id' => $this->id, 'module' => $module, 'name' => $this->name,
            'status' => $this->status, 'version' => $this->version,
            'updated_at' => $this->updated_at->toISOString(), 'values' => $values,
            'photos' => $this->photos->map(fn ($photo): array => ['id' => $photo->id, 'description' => $photo->description])->all()];
    }
}
