<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\SaveVillagerListingRequest;
use App\Http\Resources\VillagerListingResource;
use App\Models\Listing;
use App\Services\VillagerListings;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

class VillagerListingController extends Controller
{
    public function index(Request $request, VillagerListings $listings): AnonymousResourceCollection
    {
        $owner = $listings->owner($request);
        $data = $request->validate([
            'status' => ['nullable', Rule::in(['pending', 'approved', 'rejected', 'retired'])],
            'page' => ['nullable', 'integer', 'min:1'],
        ]);

        return VillagerListingResource::collection(Listing::query()
            ->where('villager_profile_id', $owner->id)
            ->when($data['status'] ?? null, fn (Builder $query, string $status): Builder => $query->where('status', $status))
            ->with(['owner.user', 'village', 'category'])
            ->orderByDesc('updated_at')->orderByDesc('id')->paginate(20)->withQueryString());
    }

    public function show(Request $request, int $listing, VillagerListings $listings): VillagerListingResource
    {
        $owner = $listings->owner($request);

        return new VillagerListingResource(Listing::query()->where('villager_profile_id', $owner->id)
            ->with(['owner.user', 'village', 'category'])->findOrFail($listing));
    }

    public function store(SaveVillagerListingRequest $request, VillagerListings $listings): VillagerListingResource
    {
        return new VillagerListingResource($listings->save($request, $request->validated()));
    }

    public function update(SaveVillagerListingRequest $request, int $listing, VillagerListings $listings): VillagerListingResource
    {
        return new VillagerListingResource($listings->save($request, $request->validated(), $listing));
    }

    public function reactivate(SaveVillagerListingRequest $request, int $listing, VillagerListings $listings): VillagerListingResource
    {
        return new VillagerListingResource($listings->save($request, $request->validated(), $listing, reactivate: true));
    }

    public function deactivate(Request $request, int $listing, VillagerListings $listings): VillagerListingResource
    {
        abort_if(array_diff(array_keys($request->all()), ['submission_version']) !== [], 422);
        $request->validate(['submission_version' => ['required', 'integer', 'min:1']]);

        return new VillagerListingResource($listings->deactivate($request, $listing, $request->integer('submission_version')));
    }
}
