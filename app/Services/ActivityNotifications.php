<?php

namespace App\Services;

use App\Models\Enquiry;
use App\Models\User;
use App\Notifications\ActivityNotification;
use Illuminate\Support\Collection;

class ActivityNotifications
{
    /** @param array<string, int|string> $target */
    public function send(?User $user, string $kind, string $title, string $message, array $target): void
    {
        if ($user && $user->is_active && in_array($user->role, ['tourist', 'villager'], true)) {
            $user->notify(new ActivityNotification(compact('kind', 'title', 'message', 'target')));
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
