<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use RuntimeException;
use SensitiveParameter;
use Throwable;

class FirebaseMessaging
{
    public function __construct(private FirebaseAccessToken $tokens) {}

    /** @param array{title: string, body: string}|null $content */
    public function send(#[SensitiveParameter] string $fid, string $notificationId, string $bindingId, ?array $content = null): bool
    {
        $project = config('services.firebase.project_id');
        if (! is_string($project) || ! preg_match('/^[a-z][a-z0-9-]{4,62}$/', $project)) {
            throw new RuntimeException('Firebase project is not configured.');
        }
        try {
            $response = Http::withToken($this->tokens->get())->acceptJson()->connectTimeout(5)->timeout(15)
                ->post('https://fcm.googleapis.com/v1/projects/'.$project.'/messages:send', ['message' => [
                    'fid' => $fid,
                    'notification' => $content ?? ['title' => 'SETU', 'body' => 'You have a new update. Open SETU to view it.'],
                    'data' => ['notification_id' => $notificationId, 'binding_id' => $bindingId],
                    'android' => ['priority' => 'HIGH', 'ttl' => '3600s', 'notification' => ['tag' => $notificationId]],
                    'apns' => ['headers' => ['apns-collapse-id' => $notificationId, 'apns-expiration' => (string) now()->addHour()->timestamp],
                        'payload' => ['aps' => ['sound' => 'default']]],
                ]]);
        } catch (Throwable) {
            throw new RuntimeException('Firebase push request failed.');
        }
        if ($response->successful()) {
            return true;
        }
        $details = $response->json('error.details', []);
        foreach (is_array($details) ? $details : [] as $detail) {
            if (is_array($detail) && ($detail['@type'] ?? null) === 'type.googleapis.com/google.firebase.fcm.v1.FcmError'
                && ($detail['errorCode'] ?? null) === 'UNREGISTERED') {
                return false;
            }
        }

        throw new RuntimeException('Firebase rejected a push request (HTTP '.$response->status().').', $response->status());
    }
}
