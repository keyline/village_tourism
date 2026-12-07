<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\District;
use App\Models\State;
use App\Models\Village;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\Rule;

class TourGeocodeController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:150', 'not_regex:/[<>\pC]/u'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_id' => ['required', 'integer', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
        ]);

        $key = config('services.google_maps.geocoding_key');
        if (! is_string($key) || $key === '') {
            return response()->json(['message' => 'Google Maps lookup is not configured.'], 503);
        }

        $state = State::query()->findOrFail($data['state_id']);
        $district = District::query()->findOrFail($data['district_id']);
        $village = Village::query()->findOrFail($data['village_id']);
        $address = implode(', ', [$data['name'], $village->name, $district->name, $state->name, 'India']);

        try {
            $response = Http::connectTimeout(3)->timeout(7)->get('https://maps.googleapis.com/maps/api/geocode/json', [
                'address' => $address,
                'components' => 'country:IN',
                'key' => $key,
            ]);
        } catch (ConnectionException) {
            return response()->json(['message' => 'Google Maps lookup is unavailable. Enter coordinates manually or try again.'], 502);
        }

        if (! $response->successful() || ! in_array($response->json('status'), ['OK', 'ZERO_RESULTS'], true)) {
            return response()->json(['message' => 'Google Maps lookup is unavailable. Check that Geocoding API and billing are enabled for the key.'], 502);
        }

        $nearby = null;
        foreach ($response->json('results', []) as $result) {
            $components = collect($result['address_components'] ?? []);
            $hasComponent = fn (string $name): bool => $components->contains(
                fn (array $component): bool => mb_strtolower(trim((string) ($component['long_name'] ?? ''))) === mb_strtolower(trim($name))
            );
            $location = $result['geometry']['location'] ?? [];
            if (! $hasComponent($district->name) || ! $hasComponent($state->name) || ! $hasComponent('India') || ! is_numeric($location['lat'] ?? null) || ! is_numeric($location['lng'] ?? null) || $location['lat'] < -90 || $location['lat'] > 90 || $location['lng'] < -180 || $location['lng'] > 180) {
                continue;
            }

            if (! ($result['partial_match'] ?? false) && $hasComponent($data['name'])) {
                return response()->json([
                    'exact' => true,
                    'latitude' => $location['lat'],
                    'longitude' => $location['lng'],
                    'formatted_address' => $result['formatted_address'],
                ]);
            }

            $nearby ??= ['latitude' => $location['lat'], 'longitude' => $location['lng'], 'formatted_address' => $result['formatted_address']];
        }

        if ($village->latitude !== null && $village->longitude !== null) {
            return response()->json([
                'exact' => false,
                'source' => 'village',
                'latitude' => (float) $village->latitude,
                'longitude' => (float) $village->longitude,
                'formatted_address' => $village->name.', '.$district->name.', '.$state->name,
            ]);
        }

        if ($nearby !== null) {
            return response()->json(['exact' => false, 'source' => 'nearby', ...$nearby]);
        }

        try {
            $villageResponse = Http::connectTimeout(3)->timeout(7)->get('https://maps.googleapis.com/maps/api/geocode/json', [
                'address' => implode(', ', [$village->name, $district->name, $state->name, 'India']),
                'components' => 'country:IN',
                'key' => $key,
            ]);
        } catch (ConnectionException) {
            return response()->json(['message' => 'Google Maps lookup is unavailable. Enter coordinates manually or try again.'], 502);
        }

        if ($villageResponse->successful() && $villageResponse->json('status') === 'OK') {
            foreach ($villageResponse->json('results', []) as $result) {
                $components = collect($result['address_components'] ?? [])->pluck('long_name')->map(fn ($name) => mb_strtolower(trim((string) $name)));
                $location = $result['geometry']['location'] ?? [];
                if ($components->contains(mb_strtolower($district->name)) && $components->contains(mb_strtolower($state->name)) && $components->contains('india') && is_numeric($location['lat'] ?? null) && is_numeric($location['lng'] ?? null) && $location['lat'] >= -90 && $location['lat'] <= 90 && $location['lng'] >= -180 && $location['lng'] <= 180) {
                    return response()->json([
                        'exact' => false,
                        'source' => ! ($result['partial_match'] ?? false) && $components->contains(mb_strtolower($village->name)) ? 'village' : 'nearby',
                        'latitude' => $location['lat'],
                        'longitude' => $location['lng'],
                        'formatted_address' => $result['formatted_address'],
                    ]);
                }
            }
        }

        return response()->json(['message' => 'Google found no tour location in this area. Choose a map point or enter coordinates manually.'], 404);
    }
}
