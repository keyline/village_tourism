<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class EnquiryResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'reference' => 'ENQ-'.str_pad((string) $this->id, 6, '0', STR_PAD_LEFT),
            'listing' => [
                'id' => $this->content_id, 'module' => $this->module,
                'name' => $this->listing_name, 'location' => $this->listing_location,
                'current_name' => $this->resource->currentListingName(),
                'display_name' => $this->resource->displayListingName(),
                'available' => $this->resource->currentListingName() !== null,
            ],
            'name' => $this->name, 'email' => $this->email, 'phone' => $this->phone ?? '',
            'message' => $this->message, 'status' => $this->status,
            'created_at' => $this->created_at->toIso8601String(),
            'reply' => $this->replied_at ? [
                'message' => $this->reply_message, 'name' => $this->replied_name,
                'replied_at' => $this->replied_at->toIso8601String(),
            ] : null,
        ];
    }
}
