<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\AppBannerResource;
use App\Models\AppBanner;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AppBannerController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        return AppBannerResource::collection(AppBanner::query()->where('status', 'active')->orderBy('sort_order')->orderBy('id')->get());
    }

    public function image(AppBanner $appBanner): StreamedResponse
    {
        abort_unless($appBanner->status === 'active' && Storage::disk('local')->exists($appBanner->image_path), 404);

        return Storage::disk('local')->response($appBanner->image_path, null, ['Content-Type' => 'image/jpeg', 'Cache-Control' => 'no-store', 'X-Content-Type-Options' => 'nosniff']);
    }
}
