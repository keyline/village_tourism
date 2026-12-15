<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AppUpdateSettingResource extends JsonResource
{
    /** @return array<string, array{minimum_version: ?string, store_url: ?string}> */
    public function toArray(Request $request): array
    {
        return [
            'android' => [
                'minimum_version' => $this->android_minimum_version,
                'store_url' => $this->android_store_url,
            ],
            'ios' => [
                'minimum_version' => $this->ios_minimum_version,
                'store_url' => $this->ios_store_url,
            ],
        ];
    }
}
