<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VillagerApplicationResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->user->name,
            'address' => $this->address,
            'phone' => $this->phone,
            'village' => new VillageResource($this->village),
            'status' => $this->approval_status,
            'submission_version' => $this->submission_version,
            'submitted_at' => ($this->submitted_at ?? $this->created_at)->toISOString(),
            'reviewed_at' => $this->reviewed_at?->toISOString(),
            'rejection_reason' => $this->rejection_reason,
        ];
    }
}
