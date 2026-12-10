<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AppBannerResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'eyebrow' => $this->eyebrow ?? '',
            'title' => $this->title,
            'tagline' => $this->tagline ?? '',
            'button_text' => $this->button_text,
            'destination' => $this->destination,
            'image_url' => parse_url(route('api.v1.app-banners.image', ['appBanner' => $this->id, 'v' => $this->version]), PHP_URL_PATH).'?v='.$this->version,
            'version' => $this->version,
        ];
    }
}
