<?php

namespace App\Services;

use Illuminate\Support\Str;

class VillagerToken
{
    public function issue(string $phone): string
    {
        $timestamp = now()->timestamp;
        $header = $this->encode(['alg' => 'HS256', 'typ' => 'JWT']);
        $payload = $this->encode([
            'sub' => $this->subject($phone),
            'jti' => (string) Str::uuid(),
            'iss' => config('app.url'),
            'aud' => 'setu-villager',
            'iat' => $timestamp,
            'nbf' => $timestamp,
            'exp' => $timestamp + (int) config('villager.session_lifetime_hours') * 3600,
        ]);

        return $header.'.'.$payload.'.'.$this->sign($header.'.'.$payload);
    }

    /** @return array<string, mixed>|null */
    public function verify(?string $token): ?array
    {
        if (! is_string($token) || strlen($token) > 4096 || count($parts = explode('.', $token)) !== 3) {
            return null;
        }
        [$header, $payload, $signature] = $parts;
        if (! hash_equals($this->sign($header.'.'.$payload), $signature)) {
            return null;
        }
        $claims = $this->decode($payload);
        $timestamp = now()->timestamp;
        if ($this->decode($header) !== ['alg' => 'HS256', 'typ' => 'JWT']
            || ! is_array($claims)
            || ! is_string($claims['sub'] ?? null)
            || ! preg_match('/^[a-f0-9]{64}$/', $claims['sub'])
            || ! is_string($claims['jti'] ?? null)
            || ! Str::isUuid($claims['jti'])
            || ($claims['iss'] ?? null) !== config('app.url')
            || ($claims['aud'] ?? null) !== 'setu-villager'
            || ! is_int($claims['iat'] ?? null)
            || ! is_int($claims['nbf'] ?? null)
            || ! is_int($claims['exp'] ?? null)
            || $claims['iat'] > $timestamp
            || $claims['nbf'] !== $claims['iat']
            || $claims['exp'] <= $timestamp
            || $claims['exp'] <= $claims['iat']
            || (int) config('villager.session_lifetime_hours') * 3600 < $claims['exp'] - $claims['iat']) {
            return null;
        }

        return $claims;
    }

    public function subject(string $phone): string
    {
        return hash_hmac('sha256', $phone, $this->key());
    }

    /** @param array<string, mixed> $value */
    private function encode(array $value): string
    {
        return rtrim(strtr(base64_encode(json_encode($value, JSON_THROW_ON_ERROR)), '+/', '-_'), '=');
    }

    /** @return array<string, mixed>|null */
    private function decode(string $value): ?array
    {
        if ($value === '' || ! preg_match('/^[A-Za-z0-9_-]+$/', $value)) {
            return null;
        }
        $decoded = base64_decode(strtr($value, '-_', '+/'), true);
        $value = $decoded === false ? null : json_decode($decoded, true);

        return is_array($value) ? $value : null;
    }

    private function sign(string $value): string
    {
        return rtrim(strtr(base64_encode(hash_hmac('sha256', $value, $this->key(), true)), '+/', '-_'), '=');
    }

    private function key(): string
    {
        $key = config('app.key');
        if (! is_string($key) || strlen($key) < 32) {
            throw new \RuntimeException('A valid application key is required for villager JWTs.');
        }

        return hash_hmac('sha256', 'setu-villager-jwt', $key, true);
    }
}
