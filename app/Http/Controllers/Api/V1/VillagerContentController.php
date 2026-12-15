<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\VillagerContentResource;
use App\Services\ContentModules;
use App\Services\VillagerContent;
use App\Services\VillagerListings;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\StreamedResponse;

class VillagerContentController extends Controller
{
    public function modules(Request $request, VillagerListings $identities): JsonResponse
    {
        $owner = $identities->owner($request);
        $modules = [];
        foreach (ContentModules::LABELS as $slug => $label) {
            $class = ContentModules::MODELS[$slug];
            $counts = $class::query()->where('created_by', $owner->user_id)->selectRaw('status, COUNT(*) AS aggregate')->groupBy('status')->pluck('aggregate', 'status')->map(fn ($count): int => (int) $count);
            $modules[] = ['id' => $slug, 'label' => $label, 'counts' => (object) $counts->all()];
        }

        return response()->json(['data' => $modules]);
    }

    public function options(Request $request, string $module, ContentModules $modules, VillagerListings $identities): JsonResponse
    {
        $identities->owner($request);

        return response()->json(['data' => $modules->options($module)]);
    }

    public function index(Request $request, string $module, ContentModules $modules, VillagerListings $identities): AnonymousResourceCollection
    {
        $owner = $identities->owner($request);
        $class = $modules->model($module);
        $data = $request->validate(['status' => ['nullable', Rule::in(['pending', 'approved', 'deapproved', 'deactivated'])], 'page' => ['nullable', 'integer', 'min:1']]);

        return VillagerContentResource::collection($class::query()->where('created_by', $owner->user_id)
            ->when($data['status'] ?? null, fn ($query, $status) => $query->where('status', $status))
            ->with($modules->relations($module))->orderByDesc('updated_at')->orderByDesc('id')->paginate(20)->withQueryString());
    }

    public function show(Request $request, string $module, int $content, ContentModules $modules, VillagerContent $submissions): VillagerContentResource
    {
        $record = $submissions->owned($request, $module, $content)->load([
            ...$modules->relations($module), 'creator.villagerProfile', 'villagers.user',
            'villages.airports' => fn (BelongsToMany $relation) => $relation->where('airports.status', 'active')->orderBy('airports.name'),
            'villages.railStations' => fn (BelongsToMany $relation) => $relation->where('rail_stations.status', 'active')->orderBy('rail_stations.name'),
        ]);
        $resource = new VillagerContentResource($record);
        $resource->includePreview = true;

        return $resource;
    }

    public function store(Request $request, string $module, VillagerContent $submissions): VillagerContentResource
    {
        return new VillagerContentResource($submissions->save($request, $module));
    }

    public function update(Request $request, string $module, int $content, VillagerContent $submissions): VillagerContentResource
    {
        return new VillagerContentResource($submissions->save($request, $module, $content));
    }

    public function deactivate(Request $request, string $module, int $content, VillagerContent $submissions): VillagerContentResource
    {
        return new VillagerContentResource($submissions->deactivate($request, $module, $content));
    }

    public function reactivate(Request $request, string $module, int $content, VillagerContent $submissions): VillagerContentResource
    {
        return new VillagerContentResource($submissions->save($request, $module, $content, true));
    }

    public function photo(Request $request, string $module, int $content, int $photo, VillagerContent $submissions): StreamedResponse
    {
        $record = $submissions->owned($request, $module, $content);
        $image = $record->photos()->findOrFail($photo);
        $request->validate(['thumbnail' => ['sometimes', 'boolean']]);
        $thumbnail = $request->boolean('thumbnail', true);

        return Storage::disk('local')->response($thumbnail ? $image->thumbnail_path : $image->path, null,
            ['Content-Type' => $thumbnail ? 'image/jpeg' : $image->mime_type,
                'Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff']);
    }
}
