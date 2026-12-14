<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\ActivityNotificationResource;
use App\Models\User;
use App\Models\VillagerProfile;
use App\Notifications\ActivityNotification;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Notifications\DatabaseNotification;

class NotificationController extends Controller
{
    private function user(Request $request): ?User
    {
        $tourist = $request->attributes->get('tourist_profile');

        return $tourist ? $tourist->user : VillagerProfile::query()->with('user')
            ->where('phone', $request->attributes->get('villager_phone'))->first()?->user;
    }

    private function inbox(Request $request): Builder
    {
        $user = $this->user($request);

        return DatabaseNotification::query()->where('notifiable_type', (new User)->getMorphClass())
            ->where('notifiable_id', $user?->id ?? 0)->where('type', ActivityNotification::class);
    }

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate(['unread' => ['sometimes', 'boolean'], 'page' => ['sometimes', 'integer', 'min:1', 'max:100000']]);
        $inbox = $this->inbox($request);
        $count = (clone $inbox)->whereNull('read_at')->count();
        $page = $inbox->when($validated['unread'] ?? false, fn (Builder $query): Builder => $query->whereNull('read_at'))
            ->orderByDesc('created_at')->orderByDesc('id')->paginate(20);

        return ActivityNotificationResource::collection($page)->additional(['unread_count' => $count])->response()
            ->header('Cache-Control', 'private, no-store');
    }

    public function read(Request $request, string $notification): JsonResponse
    {
        abort_if($request->all() !== [], 422, 'No notification details are required.');
        $item = $this->inbox($request)->findOrFail($notification);
        $item->markAsRead();

        return (new ActivityNotificationResource($item))->additional(['unread_count' => $this->inbox($request)->whereNull('read_at')->count()])
            ->response()->header('Cache-Control', 'private, no-store');
    }

    public function readAll(Request $request): JsonResponse
    {
        abort_if($request->all() !== [], 422, 'No notification details are required.');
        $this->inbox($request)->whereNull('read_at')->update(['read_at' => now(), 'updated_at' => now()]);

        return response()->json(['unread_count' => $this->inbox($request)->whereNull('read_at')->count()])
            ->header('Cache-Control', 'private, no-store');
    }
}
