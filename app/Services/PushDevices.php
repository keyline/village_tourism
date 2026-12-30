<?php

namespace App\Services;

use App\Jobs\SendActivityPush;
use App\Models\User;
use App\Models\VillagerProfile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use SensitiveParameter;
use stdClass;
use Throwable;

class PushDevices
{
    public function register(User $user, string $sessionHash, #[SensitiveParameter] string $installationKey, #[SensitiveParameter] string $fid, string $platform): string
    {
        return DB::transaction(function () use ($user, $sessionHash, $installationKey, $fid, $platform): string {
            $sessionTable = $user->role === 'tourist' ? 'tourist_sessions' : 'villager_sessions';
            $session = DB::table($sessionTable)->where('token_hash', $sessionHash)->where('expires_at', '>', now())->lockForUpdate()->first();
            abort_unless($session && $this->canSend((object) ['user_id' => $user->id, 'session_hash' => $sessionHash], $user), 401, 'Please sign in again.');
            $hash = hash('sha256', $installationKey);
            $device = DB::table('push_devices')->where('installation_hash', $hash)->lockForUpdate()->first();
            $foreign = DB::table('push_devices')->where('fid', $fid)->where('installation_hash', '!=', $hash)->exists();
            abort_if($foreign, 409, 'Please reset notification registration on this device.');
            $sameBinding = $device && (int) $device->user_id === $user->id && $device->session_hash === $sessionHash && $device->fid === $fid;
            $data = ['user_id' => $user->id, 'session_hash' => $sessionHash, 'fid' => $fid, 'platform' => $platform,
                'binding_id' => $sameBinding ? $device->binding_id : (string) Str::uuid(), 'last_seen_at' => now(), 'updated_at' => now()];
            if ($device) {
                DB::table('push_devices')->where('id', $device->id)->update($data);
            } else {
                DB::table('push_devices')->insert($data + ['installation_hash' => $hash, 'created_at' => now()]);
            }

            return $data['binding_id'];
        }, 3);
    }

    public function remove(string $sessionHash, #[SensitiveParameter] string $installationKey): void
    {
        DB::table('push_devices')->where('session_hash', $sessionHash)->where('installation_hash', hash('sha256', $installationKey))->delete();
    }

    public function canSend(stdClass $device, User $user): bool
    {
        if (! $user->is_active || (int) $device->user_id !== $user->id) {
            return false;
        }
        if ($user->role === 'tourist') {
            return DB::table('tourist_sessions')->where('token_hash', $device->session_hash)->where('user_id', $user->id)
                ->where('email', $user->email)->where('expires_at', '>', now())->exists()
                && DB::table('tourist_profiles')->where('user_id', $user->id)->where('status', 'active')->exists();
        }
        if ($user->role === 'villager') {
            $profile = VillagerProfile::query()->where('user_id', $user->id)->first();

            return $profile && DB::table('villager_sessions')->where('token_hash', $device->session_hash)
                ->where('phone', $profile->phone)->where('expires_at', '>', now())->exists();
        }

        return false;
    }

    public function queue(User $user, string $notificationId): void
    {
        if (! config('services.firebase.enabled')) {
            return;
        }
        try {
            foreach (DB::table('push_devices')->where('user_id', $user->id)->get() as $device) {
                if (! $this->canSend($device, $user)) {
                    continue;
                }
                DB::table('push_deliveries')->insertOrIgnore(['notification_id' => $notificationId, 'push_device_id' => $device->id,
                    'binding_id' => $device->binding_id, 'created_at' => now(), 'updated_at' => now()]);
            }
            DB::afterCommit(fn () => $this->dispatchPending());
        } catch (Throwable) {
            Log::warning('Push delivery could not be queued. The inbox notification remains available.');
        }
    }

    public function dispatchPending(): void
    {
        if (! config('services.firebase.enabled')) {
            return;
        }
        try {
            DB::table('push_deliveries')->whereNull('sent_at')->whereNull('failed_at')->where('created_at', '<=', now()->subDay())
                ->update(['failed_at' => now(), 'updated_at' => now()]);
            $deliveries = DB::table('push_deliveries')->whereNull('sent_at')->whereNull('failed_at')
                ->where('created_at', '>', now()->subDay())->orderBy('id')->limit(100)->pluck('id');
            foreach ($deliveries as $id) {
                SendActivityPush::dispatch($id)->onConnection(config('services.firebase.queue_connection'))
                    ->onQueue(config('services.firebase.queue'))->afterCommit();
            }
        } catch (Throwable) {
            Log::warning('Push queue is unavailable. Pending deliveries will be retried by the scheduler.');
        }
    }
}
