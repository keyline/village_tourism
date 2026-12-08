<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\AnnouncementAudience;
use App\Services\VillagerListings;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class VillagerAnnouncementController extends Controller
{
    public function __invoke(Request $request, VillagerListings $villagers, AnnouncementAudience $audience): JsonResponse
    {
        $request->validate(['page' => ['nullable', 'integer', 'min:1']]);
        $profile = $villagers->owner($request);
        $announcements = $audience->forVillager($profile)->orderByDesc('starts_at')->orderByDesc('id')
            ->paginate(20)->through(fn ($announcement): array => [
                'id' => $announcement->id,
                'title' => $announcement->title,
                'message' => $announcement->message,
                'priority' => $announcement->priority,
                'starts_at' => $announcement->starts_at->toIso8601String(),
                'expires_at' => $announcement->expires_at->toIso8601String(),
            ]);

        return response()->json($announcements);
    }
}
