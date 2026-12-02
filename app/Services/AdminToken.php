<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AdminToken
{
    public function issue(User $admin): string
    {
        $key = $this->key();
        $now = now()->timestamp;
        $claims = [
            'sub' => (string) $admin->id,
            'iat' => $now,
            'exp' => $now + 900,
            'iss' => config('admin.jwt_issuer'),
            'aud' => config('admin.jwt_audience'),
            'jti' => (string) Str::uuid(),
            'pv' => hash_hmac('sha256', $admin->password, $key),
            'tv' => $admin->admin_token_version,
        ];
        $header = $this->encode(['alg' => 'HS256', 'typ' => 'JWT']);
        $payload = $this->encode($claims);

        return $header.'.'.$payload.'.'.$this->sign($header.'.'.$payload);
    }

    /** @return array{user: User, jti: string, exp: int}|null */
    public function verify(?string $token): ?array
    {
        if (! is_string($token) || strlen($token) > 4096 || count($parts = explode('.', $token)) !== 3) {
            return null;
        }

        [$header, $payload, $signature] = $parts;

        if (! hash_equals($this->sign($header.'.'.$payload), $signature)) {
            return null;
        }

        $decodedHeader = $this->decode($header);
        $claims = $this->decode($payload);

        if ($decodedHeader !== ['alg' => 'HS256', 'typ' => 'JWT']
            || ! is_array($claims)
            || ! is_string($claims['sub'] ?? null)
            || ! ctype_digit($claims['sub'])
            || ! is_int($claims['iat'] ?? null)
            || ! is_int($claims['exp'] ?? null)
            || ! is_int($claims['tv'] ?? null)
            || ! is_string($claims['jti'] ?? null)
            || ! Str::isUuid($claims['jti'])
            || ($claims['iss'] ?? null) !== config('admin.jwt_issuer')
            || ($claims['aud'] ?? null) !== config('admin.jwt_audience')
            || $claims['iat'] > now()->timestamp
            || $claims['exp'] <= now()->timestamp
            || $claims['exp'] - $claims['iat'] > 900
            || DB::table('admin_revoked_tokens')->where('id', $claims['jti'])->exists()) {
            return null;
        }

        $admin = User::query()->find($claims['sub']);

        if (! $admin || $admin->role !== 'super_admin' || ! $admin->is_active) {
            return null;
        }

        if ($claims['tv'] !== $admin->admin_token_version) {
            return null;
        }

        if (! is_string($claims['pv'] ?? null)
            || ! hash_equals(hash_hmac('sha256', $admin->password, $this->key()), $claims['pv'])) {
            return null;
        }

        return ['user' => $admin, 'jti' => $claims['jti'], 'exp' => $claims['exp']];
    }

    public function revoke(string $id, int $expiresAt): void
    {
        DB::table('admin_revoked_tokens')->insertOrIgnore([
            'id' => $id,
            'expires_at' => now()->setTimestamp($expiresAt),
        ]);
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

        if ($decoded === false) {
            return null;
        }

        $value = json_decode($decoded, true);

        return is_array($value) ? $value : null;
    }

    private function sign(string $value): string
    {
        return rtrim(strtr(base64_encode(hash_hmac('sha256', $value, $this->key(), true)), '+/', '-_'), '=');
    }

    private function key(): string
    {
        $key = config('admin.jwt_key');

        if (! is_string($key) || strlen($key) < 32) {
            throw new \RuntimeException('ADMIN_JWT_KEY must contain at least 32 characters.');
        }

        return $key;
    }
}
