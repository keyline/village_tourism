<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\Village;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\Rule;

class VillageMapCenterController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $data = $request->validate([
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'taluka_id' => ['nullable', 'integer', Rule::exists('talukas', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
        ]);

        $key = config('services.google_maps.geocoding_key');
        if (! is_string($key) || $key === '') {
            return response()->json(['message' => 'Google Maps is not configured.'], 503);
        }

        $state = State::query()->findOrFail($data['state_id']);
        $district = District::query()->findOrFail($data['district_id']);
        $taluka = isset($data['taluka_id']) ? Taluka::query()->findOrFail($data['taluka_id']) : null;

        foreach (array_filter([$taluka?->name, $district->name]) as $area) {
            try {
                $response = Http::connectTimeout(3)->timeout(7)->get('https://maps.googleapis.com/maps/api/geocode/json', [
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
                $location = $result['geometry']['location'] ?? [];
                if (! $hasComponent($district->name) || ! $hasComponent($state->name) || ! $hasComponent('India')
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

        return response()->json(['message' => 'No map center was found for this district.'], 404);
    }
}
