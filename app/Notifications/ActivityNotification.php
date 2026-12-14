<?php

namespace App\Notifications;

use Illuminate\Notifications\Notification;

class ActivityNotification extends Notification
{
    /** @param array{kind: string, title: string, message: string, target: array<string, int|string>} $activity */
    public function __construct(private array $activity) {}

    /** @return array<int, string> */
    public function via(object $notifiable): array
    {
        return ['database'];
    }

    /** @return array{kind: string, title: string, message: string, target: array<string, int|string>} */
    public function toDatabase(object $notifiable): array
    {
        return $this->activity;
    }
}
