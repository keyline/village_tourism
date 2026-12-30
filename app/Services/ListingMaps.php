<?php

namespace App\Services;

use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\Village;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\Response;

class ListingMaps
{
    private const REGION_OVERVIEWS = [
        'Odisha' => ['latitude' => 20.5, 'longitude' => 84.5, 'zoom' => 7],
        'Jharkhand' => ['latitude' => 23.6, 'longitude' => 85.3, 'zoom' => 7],
    ];

    public function image(Request $request): Response
    {
        $data = $request->validate([
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'zoom' => ['required', 'integer', Rule::in(range(5, 19))],
            'width' => ['sometimes', 'integer', 'between:240,600'],
            'height' => ['sometimes', 'integer', 'between:120,600'],
        ]);

        $key = config('services.google_maps.geocoding_key');
        abort_if(! is_string($key) || $key === '', 503);

        try {
            $map = $this->httpClient(8)->get('https://maps.googleapis.com/maps/api/staticmap', [
                'center' => $data['latitude'].','.$data['longitude'],
                'zoom' => $data['zoom'],
                'size' => ($data['width'] ?? 600).'x'.($data['height'] ?? (int) round(($data['width'] ?? 600) * 2 / 3)),
                'maptype' => 'roadmap',
                'key' => $key,
            ]);
        } catch (ConnectionException) {
            abort(502, 'Map is unavailable.');
        }

        abort_unless($map->successful() && str_starts_with($map->header('Content-Type'), 'image/'), 502, 'Map is unavailable.');

        return response($map->body(), 200, ['Content-Type' => $map->header('Content-Type'), 'Cache-Control' => 'private, no-store']);
    }

    public function center(Request $request): JsonResponse
    {
        $data = $request->validate([
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_id' => ['nullable', 'integer', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'taluka_id' => ['nullable', 'integer', Rule::exists('talukas', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
        ]);

        if (isset($data['village_id'])) {
            $village = Village::query()->active()->findOrFail($data['village_id']);
            if ($village->latitude !== null && $village->longitude !== null) {
                return response()->json(['latitude' => (float) $village->latitude, 'longitude' => (float) $village->longitude, 'zoom' => 15, 'source' => 'village']);
            }
        }

        $key = config('services.google_maps.geocoding_key');
        if (! is_string($key) || $key === '') {
            return response()->json(['message' => 'Google Maps is not configured.'], 503);
        }

        $state = State::query()->findOrFail($data['state_id']);
        $district = District::query()->findOrFail($data['district_id']);
        $taluka = isset($data['taluka_id']) ? Taluka::query()->findOrFail($data['taluka_id']) : null;

        foreach (array_filter([$taluka?->name, $district->name]) as $area) {
            try {
                $response = $this->httpClient(7)->get('https://maps.googleapis.com/maps/api/geocode/json', [
                    'address' => implode(', ', array_unique([$area, $district->name, $state->name, 'India'])),
                    'components' => 'country:IN',
                    'key' => $key,
                ]);
            } catch (ConnectionException) {
                break;
            }

            if (! $response->successful() || $response->json('status') !== 'OK') {
                continue;
            }

            foreach ($response->json('results', []) as $result) {
                $components = collect($result['address_components'] ?? []);
                $hasComponent = fn (string $name): bool => $components->contains(
                    fn (array $component): bool => mb_strtolower(trim((string) ($component['long_name'] ?? ''))) === mb_strtolower(trim($name))
                );
                $hasDistrict = $components->contains(
                    fn (array $component): bool => $this->normalizeAreaName((string) ($component['long_name'] ?? '')) === $this->normalizeAreaName($district->name)
                );
                $location = $result['geometry']['location'] ?? [];
                if (! $hasDistrict || ! $hasComponent($state->name) || ! $hasComponent('India')
                    || ! is_numeric($location['lat'] ?? null) || ! is_numeric($location['lng'] ?? null)
                    || $location['lat'] < -90 || $location['lat'] > 90 || $location['lng'] < -180 || $location['lng'] > 180) {
                    continue;
                }

                return response()->json([
                    'latitude' => $location['lat'],
                    'longitude' => $location['lng'],
                    'zoom' => $taluka && $area === $taluka->name ? 12 : 10,
                    'source' => 'area',
                ]);
            }
        }

        $nearbyVillage = Village::query()->active()
            ->where('district_id', $district->id)
            ->whereNotNull('latitude')->whereNotNull('longitude')
            ->when($taluka, fn ($query) => $query->orderByRaw('CASE WHEN taluka_id = ? THEN 0 ELSE 1 END', [$taluka->id]))
            ->orderBy('id')->first(['latitude', 'longitude']);

        if ($nearbyVillage) {
            return response()->json([
                'latitude' => (float) $nearbyVillage->latitude,
                'longitude' => (float) $nearbyVillage->longitude,
                'zoom' => 11,
                'source' => 'nearby_village',
            ]);
        }

        $overview = self::REGION_OVERVIEWS[$state->name] ?? null;
        if ($overview !== null) {
            return response()->json([
                ...$overview,
                'source' => 'state_overview',
                'approximate' => true,
                'message' => 'Showing an overview of '.$state->name.'. Zoom in and choose the exact place.',
            ]);
        }

        return response()->json(['message' => 'No map center was found for this district.'], 404);
    }

    private function normalizeAreaName(string $name): string
    {
        $name = mb_strtolower(trim($name));

        return preg_replace('/^(?:district of|district)\s+|\s+district$/u', '', $name);
    }

    private function httpClient(int $timeout): PendingRequest
    {
        $client = Http::connectTimeout(3)->timeout($timeout);
        if (PHP_OS_FAMILY === 'Windows' && defined('CURLSSLOPT_NATIVE_CA')) {
            $client->withOptions(['curl' => [CURLOPT_SSL_OPTIONS => CURLSSLOPT_NATIVE_CA]]);
        }

        return $client;
    }
}
