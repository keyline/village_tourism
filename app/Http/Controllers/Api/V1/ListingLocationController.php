<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\ListingMaps;
use App\Services\VillagerListings;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class ListingLocationController extends Controller
{
    public function image(Request $request, ListingMaps $maps, VillagerListings $identities): Response
    {
        $identities->owner($request);

        return $maps->image($request);
    }

    public function center(Request $request, ListingMaps $maps, VillagerListings $identities): JsonResponse
    {
        $identities->owner($request);

        return $maps->center($request);
    }
}
