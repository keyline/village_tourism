<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\StateResource;
use App\Models\Village;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class StateController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        $states = Village::query()->active()
            ->select('state')->distinct()->orderBy('state')->get();

        return StateResource::collection($states);
    }
}
