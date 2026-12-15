<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\AppUpdateSettingResource;
use App\Models\AppUpdateSetting;
use Illuminate\Http\JsonResponse;

class AppUpdateSettingController extends Controller
{
    public function show(): JsonResponse
    {
        return (new AppUpdateSettingResource(AppUpdateSetting::query()->find(1) ?? new AppUpdateSetting))
            ->response()->header('Cache-Control', 'no-store');
    }
}
