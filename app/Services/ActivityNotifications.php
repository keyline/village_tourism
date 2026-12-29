<?php

namespace App\Services;

use App\Models\Enquiry;
use App\Models\User;
use App\Notifications\ActivityNotification;
use Illuminate\Support\Collection;
use Illuminate\Support\Str;

class ActivityNotifications
{
    public function __construct(private PushDevices $pushDevices) {}

    /** @param array<string, int|string> $target */
    public function send(?User $user, string $kind, string $title, string $message, array $target): void
    {
        if ($user && $user->is_active && in_array($user->role, ['tourist', 'villager'], true)) {
            $notification = new ActivityNotification(compact('kind', 'title', 'message', 'target'));
            $notification->id = (string) Str::uuid();
            $user->notify($notification);
            $this->pushDevices->queue($user, $notification->id);
        }
    }

    /** @param Collection<int, int> $userIds */
    public function enquiryReceived(Enquiry $enquiry, Collection $userIds): void
    {
        foreach (User::query()->whereKey($userIds)->where('role', 'villager')->get() as $user) {
            $this->send($user, 'enquiry-received', 'New enquiry', $enquiry->listing_name, ['id' => $enquiry->id]);
        }
    }

    public function enquiryReplied(Enquiry $enquiry): void
    {
        $this->send($enquiry->tourist?->user, 'enquiry-replied', 'Reply received', $enquiry->listing_name, ['id' => $enquiry->id]);
    }
}
