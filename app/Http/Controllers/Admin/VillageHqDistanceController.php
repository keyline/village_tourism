<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\District;
use App\Models\Headquarter;
use App\Models\State;
use App\Models\Taluka;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\Rule;

class VillageHqDistanceController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $data = $request->validate([
            'headquarter_id' => ['required', 'integer', Rule::exists('headquarters', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'taluka_id' => ['nullable', 'integer', Rule::exists('talukas', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'name' => [Rule::requiredIf(! $request->filled('latitude')), 'nullable', 'string', 'max:255', 'not_regex:/[<>\pC]/u'],
            'latitude' => ['nullable', 'required_with:longitude', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'required_with:latitude', 'numeric', 'between:-180,180'],
        ]);

        $key = config('services.google_maps.geocoding_key');
        if (! is_string($key) || $key === '') {
            return response()->json(['message' => 'Google Maps distance lookup is not configured.'], 503);
        }

        $headquarter = Headquarter::query()->findOrFail($data['headquarter_id']);
        $headquarterArea = DB::table('district_headquarter')
            ->join('districts', 'districts.id', '=', 'district_headquarter.district_id')
            ->join('states', 'states.id', '=', 'districts.state_id')
            ->where('district_headquarter.headquarter_id', $headquarter->id)
            ->first(['districts.name as district_name', 'states.name as state_name']);
        $stateName = $headquarterArea?->state_name ?? State::query()->findOrFail($data['state_id'])->name;
        $districtName = $headquarterArea?->district_name ?? District::query()->findOrFail($data['district_id'])->name;
        $latitude = $data['latitude'] ?? null;
        $longitude = $data['longitude'] ?? null;

        if ($latitude === null || $longitude === null) {
            $state = State::query()->findOrFail($data['state_id']);
            $district = District::query()->findOrFail($data['district_id']);
            $taluka = isset($data['taluka_id']) ? Taluka::query()->findOrFail($data['taluka_id']) : null;
            try {
                $geocode = Http::connectTimeout(3)->timeout(7)->get('https://maps.googleapis.com/maps/api/geocode/json', [
                    'address' => implode(', ', array_filter([$data['name'], $taluka?->name, $district->name, $state->name, 'India'])),
                    'components' => 'country:IN',
                    'key' => $key,
                ]);
            } catch (ConnectionException) {
                return response()->json(['message' => 'Village lookup is unavailable. Enter its coordinates manually or try again.'], 502);
            }

            if (! $geocode->successful() || $geocode->json('status') !== 'OK') {
                return response()->json(['message' => 'The village could not be located. Enter its coordinates manually.'], 404);
            }

            foreach ($geocode->json('results', []) as $result) {
                $components = collect($result['address_components'] ?? [])->pluck('long_name')->map(fn ($name) => mb_strtolower(trim((string) $name)));
                $location = $result['geometry']['location'] ?? [];
                if (! ($result['partial_match'] ?? false) && $components->contains(mb_strtolower(trim($data['name']))) && $components->contains(mb_strtolower($district->name)) && $components->contains(mb_strtolower($state->name)) && $components->contains('india') && is_numeric($location['lat'] ?? null) && is_numeric($location['lng'] ?? null) && $location['lat'] >= -90 && $location['lat'] <= 90 && $location['lng'] >= -180 && $location['lng'] <= 180) {
                    $latitude = $location['lat'];
                    $longitude = $location['lng'];

                    break;
                }
            }

            if ($latitude === null || $longitude === null) {
                return response()->json(['message' => 'Google could not verify this village. Select its point on the map before calculating distance.'], 404);
            }
        }

        try {
            $response = Http::connectTimeout(3)->timeout(8)->get('https://maps.googleapis.com/maps/api/distancematrix/json', [
                'origins' => implode(', ', [$headquarter->name, $districtName, $stateName, 'India']),
                'destinations' => $latitude.','.$longitude,
                'mode' => 'driving',
                'key' => $key,
            ]);
        } catch (ConnectionException) {
            return response()->json(['message' => 'Distance lookup is unavailable. Enter the distance manually or try again.'], 502);
        }

        if (! $response->successful() || $response->json('status') !== 'OK') {
            return response()->json(['message' => 'Google Maps could not calculate the driving distance. Enter it manually or try again.'], 502);
        }

        $distanceMeters = $response->json('rows.0.elements.0.distance.value');
        if ($response->json('rows.0.elements.0.status') !== 'OK' || ! is_numeric($distanceMeters) || $distanceMeters < 0 || $distanceMeters > 999999990) {
            return response()->json(['message' => 'No driving route was found. Enter the distance manually.'], 404);
        }

        return response()->json(['distance_km' => round($distanceMeters / 1000, 2), 'latitude' => $latitude, 'longitude' => $longitude]);
    }
}
