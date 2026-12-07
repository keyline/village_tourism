<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\Response;

class VillageMapController extends Controller
{
    public function __invoke(Request $request): Response
    {
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'zoom' => ['required', 'integer', Rule::in(range(5, 19))],
        ]);

        $key = config('services.google_maps.geocoding_key');
        abort_if(! is_string($key) || $key === '', 503);

        try {
            $map = Http::connectTimeout(3)->timeout(8)->get('https://maps.googleapis.com/maps/api/staticmap', [
                'center' => $data['latitude'].','.$data['longitude'],
                'zoom' => $data['zoom'],
                'size' => '600x400',
                'maptype' => 'roadmap',
                'key' => $key,
            ]);
        } catch (ConnectionException) {
            abort(502, 'Map is unavailable.');
        }

        abort_unless($map->successful() && str_starts_with($map->header('Content-Type'), 'image/'), 502, 'Map is unavailable.');

        return response($map->body(), 200, ['Content-Type' => $map->header('Content-Type'), 'Cache-Control' => 'private, no-store']);
    }
}
