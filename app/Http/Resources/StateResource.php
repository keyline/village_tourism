<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Str;

class StateResource extends JsonResource
{
    /** @return array{id: string, name: string} */
    public function toArray(Request $request): array
    {
        return [
            'id' => Str::slug($this->state),
            'name' => $this->state,
        ];
    }
}
