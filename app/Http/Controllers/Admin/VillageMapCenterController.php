<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\ListingMaps;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class VillageMapCenterController extends Controller
{
    public function __invoke(Request $request, ListingMaps $maps): JsonResponse
    {
        return $maps->center($request);
    }
}
