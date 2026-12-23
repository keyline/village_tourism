<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\TouristListingResource;
use App\Models\AppContactSetting;
use App\Services\ContentModules;
use App\Services\TouristCatalog;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\StreamedResponse;

class TouristListingController extends Controller
{
    public function index(Request $request, TouristCatalog $catalog): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'module' => ['nullable', Rule::in(array_keys(ContentModules::MODELS))],
            'explore_tab' => ['nullable', Rule::in(array_keys(TouristCatalog::EXPLORE_MODULES))],
            'exclude_module' => ['nullable', Rule::in(array_keys(ContentModules::MODELS))],
            'q' => ['nullable', 'string', 'max:120'],
            'category' => ['nullable', 'string', 'max:150'],
            'community' => ['nullable', 'string', 'max:150'],
            'state_id' => ['nullable', 'integer', 'min:1'],
            'district_id' => ['nullable', 'integer', 'min:1'],
            'village_id' => ['nullable', 'integer', 'min:1'],
            'sort' => ['required_with:latitude,longitude,radius_km', 'nullable', Rule::in(['newest', 'name', 'nearest'])],
            'latitude' => ['required_if:sort,nearest', 'required_with:longitude,radius_km', 'numeric', 'between:-90,90'],
            'longitude' => ['required_if:sort,nearest', 'required_with:latitude,radius_km', 'numeric', 'between:-180,180'],
            'radius_km' => ['required_if:sort,nearest', 'required_with:latitude,longitude', 'numeric', 'between:1,100'],
            'page' => ['nullable', 'integer', 'min:1', 'max:100000'],
        ]);

        $request->attributes->set('public_support_contact', AppContactSetting::query()->find(1));

        return TouristListingResource::collection($catalog->listings($filters));
    }

    public function show(Request $request, string $module, int $content, TouristCatalog $catalog): TouristListingResource
    {
        $request->attributes->set('public_support_contact', AppContactSetting::query()->find(1));

        return new TouristListingResource($catalog->find($module, $content));
    }

    public function photo(Request $request, string $module, int $content, int $photo, TouristCatalog $catalog): StreamedResponse
    {
        $record = $catalog->query($module)->findOrFail($content);
        $image = $record->photos()->findOrFail($photo);
        $request->validate(['thumbnail' => ['sometimes', 'boolean']]);
        $thumbnail = $request->boolean('thumbnail', true);
        $path = $thumbnail ? $image->thumbnail_path : $image->path;
        abort_unless(Storage::disk('local')->exists($path), 404);

        return Storage::disk('local')->response($path, null, [
            'Content-Type' => $thumbnail ? 'image/jpeg' : $image->mime_type,
            'Cache-Control' => 'no-store', 'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
