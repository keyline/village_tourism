<?php

namespace App\Jobs;

use App\Models\Enquiry;
use App\Models\User;
use App\Notifications\ActivityNotification;
use App\Services\FirebaseMessaging;
use App\Services\ListingDescription;
use App\Services\PushDevices;
use Illuminate\Contracts\Queue\ShouldBeUnique;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Queue\Middleware\WithoutOverlapping;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use RuntimeException;
use Throwable;

class SendActivityPush implements ShouldBeUnique, ShouldQueue
{
    use Queueable;

    public int $tries = 4;

    public int $timeout = 45;

    public int $uniqueFor = 86400;

    public function __construct(public int $deliveryId) {}

    public function uniqueId(): string
    {
        return (string) $this->deliveryId;
    }

    /** @return list<int> */
    public function backoff(): array
    {
        return [60, 180, 600];
    }

    /** @return list<WithoutOverlapping> */
    public function middleware(): array
    {
        return [(new WithoutOverlapping('push-delivery:'.$this->deliveryId))->releaseAfter(10)->expireAfter(60)];
    }

    public function handle(PushDevices $devices, FirebaseMessaging $firebase): void
    {
        if (! config('services.firebase.enabled')) {
            return;
        }
        $delivery = DB::table('push_deliveries')->find($this->deliveryId);
        if (! $delivery || $delivery->sent_at || $delivery->failed_at) {
            return;
        }
        $device = DB::table('push_devices')->find($delivery->push_device_id);
        $notification = DatabaseNotification::query()->find($delivery->notification_id);
        $user = $device ? User::query()->find($device->user_id) : null;
        if (! $device || ! $notification || ! $user || $device->binding_id !== $delivery->binding_id
            || $notification->type !== ActivityNotification::class || $notification->notifiable_type !== $user->getMorphClass()
            || (int) $notification->notifiable_id !== $user->id || $notification->read_at
            || $notification->created_at->lt(now()->subDay()) || ! $devices->canSend($device, $user)) {
            $this->failed(null);

            return;
        }
        try {
            $sent = $firebase->send($device->fid, $notification->id, $device->binding_id, $this->notificationContent($notification, $user));
        } catch (RuntimeException $exception) {
            if ($exception->getCode() >= 400 && $exception->getCode() < 500
                && ! in_array($exception->getCode(), [408, 429], true)) {
                $this->failed($exception);
                $this->fail($exception);

                return;
            }

            throw $exception;
        }
        if (! $sent) {
            DB::table('push_devices')->where('id', $device->id)->where('binding_id', $device->binding_id)->delete();

            return;
        }
        DB::table('push_deliveries')->where('id', $this->deliveryId)->update(['sent_at' => now(), 'updated_at' => now()]);
    }

    /** @return array{title: string, body: string}|null */
    private function notificationContent(DatabaseNotification $notification, User $user): ?array
    {
        $enquiryId = $notification->data['target']['id'] ?? null;
        if (($notification->data['kind'] ?? null) !== 'enquiry-replied' || $user->role !== 'tourist'
            || ! is_int($enquiryId) || $enquiryId <= 0) {
            return null;
        }
        $enquiry = Enquiry::query()->whereKey($enquiryId)->where('status', 'replied')->whereNotNull('reply_message')
            ->whereHas('tourist', fn (Builder $query): Builder => $query->where('user_id', $user->id))
            ->first(['listing_name', 'reply_message']);
        if (! $enquiry) {
            return null;
        }
        $descriptions = app(ListingDescription::class);
        $listingName = Str::limit(Str::squish($descriptions->plainText($enquiry->listing_name)), 80);
        $reply = Str::limit(Str::squish($descriptions->plainText($enquiry->reply_message)), 140);

        return ['title' => 'Reply received', 'body' => ($listingName !== '' ? $listingName.': ' : '')
            .($reply !== '' ? $reply : 'Open SETU to read the reply.')];
    }

    public function failed(?Throwable $exception): void
    {
        DB::table('push_deliveries')->where('id', $this->deliveryId)->update(['failed_at' => now(), 'updated_at' => now()]);
    }
}
