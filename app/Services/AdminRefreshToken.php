<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Cookie;

class AdminRefreshToken
{
    public const LIFETIME_MINUTES = 10080;

    public function issue(User $admin): string
    {
        $id = (string) Str::uuid();
        $token = $id.'.'.bin2hex(random_bytes(32));

        DB::table('admin_refresh_tokens')->insert([
            'id' => $id,
            'user_id' => $admin->id,
            'token_hash' => $this->hash($token),
            'token_version' => $admin->admin_token_version,
            'expires_at' => now()->addMinutes(self::LIFETIME_MINUTES),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        return $token;
    }

    /** @return array{admin: User, token: string}|null */
    public function rotate(?string $token): ?array
    {
        $id = $this->id($token);

        if (! $id) {
            return null;
        }

        return DB::transaction(function () use ($id, $token): ?array {
            $record = DB::table('admin_refresh_tokens')->where('id', $id)->lockForUpdate()->first();

            if (! $record || $record->revoked_at || now()->greaterThanOrEqualTo($record->expires_at)) {
                return null;
            }

            if (! hash_equals($record->token_hash, $this->hash($token))) {
                DB::table('admin_refresh_tokens')->where('id', $id)->update(['revoked_at' => now()]);

                return null;
            }

            $admin = User::query()->find($record->user_id);

            if (! $admin || $admin->role !== 'super_admin' || ! $admin->is_active
                || $admin->admin_token_version !== $record->token_version) {
                DB::table('admin_refresh_tokens')->where('id', $id)->update(['revoked_at' => now()]);

                return null;
            }

            $replacement = $id.'.'.bin2hex(random_bytes(32));
            DB::table('admin_refresh_tokens')->where('id', $id)->update([
                'token_hash' => $this->hash($replacement),
                'updated_at' => now(),
            ]);

            return ['admin' => $admin, 'token' => $replacement];
        });
    }

    public function revoke(?string $token): void
    {
        $id = $this->id($token);

        if (! $id) {
            return;
        }

        DB::transaction(function () use ($id, $token): void {
            $record = DB::table('admin_refresh_tokens')->where('id', $id)->lockForUpdate()->first();

            if ($record && ! $record->revoked_at && hash_equals($record->token_hash, $this->hash($token))) {
                DB::table('admin_refresh_tokens')->where('id', $id)->update(['revoked_at' => now()]);
            }
        });
    }

    public function cookie(string $token): Cookie
    {
        return cookie('admin_refresh', $token, self::LIFETIME_MINUTES, '/', null,
            ! app()->environment('local', 'testing'), true, false, 'strict');
    }

    private function id(?string $token): ?string
    {
        if (! is_string($token) || ! preg_match('/^([a-f0-9-]{36})\.[a-f0-9]{64}$/', $token, $matches)
            || ! Str::isUuid($matches[1])) {
            return null;
        }

        return $matches[1];
    }

    private function hash(string $token): string
    {
        $key = config('admin.jwt_key');

        if (! is_string($key) || strlen($key) < 32) {
            throw new \RuntimeException('ADMIN_JWT_KEY must contain at least 32 characters.');
        }

        return hash_hmac('sha256', $token, $key);
    }
}
