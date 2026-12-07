<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Str;

class VillagerApplicationResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        $state = $this->stateRecord ?? $this->village?->stateRecord;
        $district = $this->districtRecord ?? $this->village?->districtRecord;

        return [
            'id' => $this->id,
            'name' => $this->user->name,
            'email' => $this->user->email,
            'state' => $state ? ['id' => Str::slug($state->name), 'name' => $state->name, 'state_id' => $state->id] : null,
            'district' => $district ? ['id' => $district->id, 'name' => $district->name, 'state_id' => $district->state_id] : null,
            'address' => $this->address,
            'phone' => $this->phone,
            'village' => $this->village ? new VillageResource($this->village) : null,
            'villages' => VillageResource::collection($this->whenLoaded('villages', fn () => $this->villages->collect()->prepend($this->village)->filter()->unique('id')->values())),
            'villager_type' => $this->villager_type,
            'guide_type' => $this->guide_type,
            'other_type' => $this->other_type,
            'status' => $this->approval_status,
            'submission_version' => $this->submission_version,
            'submitted_at' => ($this->submitted_at ?? $this->created_at)->toISOString(),
            'reviewed_at' => $this->reviewed_at?->toISOString(),
            'rejection_reason' => $this->rejection_reason,
        ];
    }
}
