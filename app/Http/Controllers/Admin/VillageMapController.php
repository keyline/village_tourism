<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Services\ListingMaps;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class VillageMapController extends Controller
{
    public function __invoke(Request $request, ListingMaps $maps): Response
    {
        return $maps->image($request);
    }
}
