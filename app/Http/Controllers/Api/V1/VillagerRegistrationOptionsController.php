<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\VillagerProfile;
use Illuminate\Http\JsonResponse;

class VillagerRegistrationOptionsController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json(['data' => [
            'villager_types' => array_map(fn (string $type): array => [
                'value' => $type,
                'detail_field' => $type === 'Guide Tour Agency' ? 'guide_type' : 'other_type',
            ], VillagerProfile::VILLAGER_TYPES),
            'guide_types' => VillagerProfile::GUIDE_TYPES,
        ]]);
    }
}
