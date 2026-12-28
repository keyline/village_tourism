<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\EnquiryResource;
use App\Models\Enquiry;
use App\Services\Enquiries;
use App\Services\VillagerListings;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class VillagerEnquiryController extends Controller
{
    public function index(Request $request, VillagerListings $identities): AnonymousResourceCollection
    {
        $owner = $identities->owner($request);
        $request->validate(['page' => ['nullable', 'integer', 'min:1', 'max:100000']]);

        return EnquiryResource::collection(Enquiry::query()->with('listing')->whereHas('recipients', fn ($query) => $query->where('villager_profiles.id', $owner->id))
            ->orderByDesc('id')->paginate(20)->withQueryString());
    }

    public function show(Request $request, int $enquiry, VillagerListings $identities): EnquiryResource
    {
        $owner = $identities->owner($request);

        return new EnquiryResource(Enquiry::query()->with('listing')->whereHas('recipients', fn ($query) => $query->where('villager_profiles.id', $owner->id))->findOrFail($enquiry));
    }

    public function reply(Request $request, int $enquiry, Enquiries $enquiries): EnquiryResource
    {
        abort_if(array_diff(array_keys($request->all()), ['message']) !== [], 422, 'Unexpected reply fields.');
        $data = $request->validate(['message' => ['required', 'string', 'max:2000']]);

        return new EnquiryResource($enquiries->reply($request, $enquiry, $data['message'])->load('listing'));
    }
}
