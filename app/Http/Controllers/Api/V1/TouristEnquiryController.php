<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\EnquiryResource;
use App\Models\Enquiry;
use App\Rules\PhoneNumber;
use App\Services\Enquiries;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class TouristEnquiryController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['page' => ['nullable', 'integer', 'min:1', 'max:100000']]);

        return EnquiryResource::collection(Enquiry::query()->with('listing')->where('tourist_profile_id', $request->attributes->get('tourist_profile')->id)
            ->orderByDesc('id')->paginate(20)->withQueryString());
    }

    public function show(Request $request, int $enquiry): EnquiryResource
    {
        return new EnquiryResource(Enquiry::query()->with('listing')->where('tourist_profile_id', $request->attributes->get('tourist_profile')->id)->findOrFail($enquiry));
    }

    public function store(Request $request, string $module, int $content, Enquiries $enquiries): EnquiryResource
    {
        abort_if(array_diff(array_keys($request->all()), ['name', 'phone', 'message', 'request_key']) !== [], 422, 'Unexpected enquiry fields.');
        $data = $request->validate([
            'name' => ['required', 'string', 'max:80'],
            'phone' => ['nullable', 'string', 'max:30', new PhoneNumber],
            'message' => ['required', 'string', 'min:10', 'max:1000'],
            'request_key' => ['required', 'string', 'regex:/^[a-f0-9]{32}$/'],
        ]);

        return new EnquiryResource($enquiries->submit($request, $module, $content, $data)->load('listing'));
    }
}
