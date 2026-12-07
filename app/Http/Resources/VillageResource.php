<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VillageResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'district' => $this->relationLoaded('districtRecord') ? ($this->districtRecord?->name ?? $this->district) : $this->district,
            'state' => $this->relationLoaded('stateRecord') ? ($this->stateRecord?->name ?? $this->state) : $this->state,
            'state_id' => $this->when($this->state_id !== null, $this->state_id),
            'district_id' => $this->when($this->district_id !== null, $this->district_id),
        ];
    }
}
