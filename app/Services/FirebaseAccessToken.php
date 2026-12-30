<?php

namespace App\Services;

use Google\Auth\Credentials\ServiceAccountCredentials;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use RuntimeException;
use Throwable;

class FirebaseAccessToken
{
    public function get(): string
    {
        $path = config('services.firebase.credentials');
        if (! is_string($path) || ! is_file($path) || ! is_readable($path)) {
            throw new RuntimeException('Firebase server credentials are not configured.');
        }
        $key = 'firebase-access:'.hash('sha256', $path.'|'.filemtime($path));

        return Cache::remember($key, now()->addMinutes(50), function () use ($path): string {
            try {
                $credentials = json_decode(file_get_contents($path), true, 512, JSON_THROW_ON_ERROR);
                if (($credentials['type'] ?? null) !== 'service_account'
                    || ($credentials['project_id'] ?? null) !== config('services.firebase.project_id')
                    || ($credentials['token_uri'] ?? null) !== 'https://oauth2.googleapis.com/token') {
                    throw new RuntimeException('Invalid Firebase credentials.');
                }
                $auth = new ServiceAccountCredentials('https://www.googleapis.com/auth/firebase.messaging', $credentials);
                $token = $auth->fetchAuthToken(Http::connectTimeout(5)->timeout(15)->buildClient()->send(...));
                if (! is_string($token['access_token'] ?? null) || $token['access_token'] === '') {
                    throw new RuntimeException('No access token was issued.');
                }

                return $token['access_token'];
            } catch (Throwable) {
                // Keep credentials and OAuth response details out of queued-job exceptions.
                throw new RuntimeException('Firebase server authentication failed.');
            }
        });
    }
}
