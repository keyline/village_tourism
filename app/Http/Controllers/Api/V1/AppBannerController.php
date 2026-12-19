<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\AppBannerResource;
use App\Models\AppBanner;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AppBannerController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate([
            'state_id' => ['nullable', 'integer', 'min:1', Rule::exists('states', 'id')->where('status', 'active')->whereIn('name', AppBanner::STATE_NAMES)],
        ]);

        return AppBannerResource::collection(AppBanner::query()->where('status', 'active')
            ->forState(isset($data['state_id']) ? (int) $data['state_id'] : null)->displayOrder()->get());
    }

    public function image(AppBanner $appBanner): StreamedResponse
    {
        abort_unless($appBanner->status === 'active' && Storage::disk('local')->exists($appBanner->image_path), 404);

        return Storage::disk('local')->response($appBanner->image_path, null, ['Content-Type' => 'image/jpeg', 'Cache-Control' => 'no-store', 'X-Content-Type-Options' => 'nosniff']);
    }
}
