<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VillagerListingResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id, 'title' => $this->title, 'description' => $this->description,
            'type' => $this->type, 'category' => new CategoryResource($this->category),
            'village' => new VillageResource($this->village), 'host' => $this->owner->user->name,
            'price' => $this->price, 'price_unit' => $this->price_unit, 'photos' => $this->photos,
            'event_date' => $this->event_date?->toISOString(),
            'event_end_date' => $this->event_end_date?->toISOString(), 'event_venue' => $this->event_venue ?? '',
            'status' => $this->status, 'rejection_reason' => $this->rejection_reason,
            'submission_version' => $this->submission_version,
            'submitted_at' => $this->submitted_at?->toISOString(), 'updated_at' => $this->updated_at->toISOString(),
        ];
    }
}
