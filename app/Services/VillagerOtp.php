<?php

namespace App\Services;

use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class VillagerOtp
{
    /** @return array<string, mixed> */
    public function request(string $phone): array
    {
        abort_unless(app()->environment('local', 'testing') && config('villager.otp_driver') === 'local', 503, 'SMS verification is not configured yet. Please try again later.');

        return DB::transaction(function () use ($phone): array {
            DB::table('villager_otp_challenges')->insertOrIgnore([
                'phone' => $phone, 'id' => (string) Str::uuid(), 'code_hash' => '',
                'expires_at' => now(), 'created_at' => now(), 'updated_at' => now(),
            ]);
            $previous = DB::table('villager_otp_challenges')->where('phone', $phone)->lockForUpdate()->first();
            if ($previous->last_sent_at !== null) {
                $retryAfter = max(0, now()->diffInSeconds(Carbon::parse($previous->last_sent_at)->addSeconds(config('villager.otp_resend_seconds')), false));
                abort_if($retryAfter > 0, 429, 'Please wait before requesting another code.');
            }
            $id = (string) Str::uuid();
            $code = (string) random_int(100000, 999999);
            DB::table('villager_otp_challenges')->where('phone', $phone)->update([
                'id' => $id, 'code_hash' => $this->hash($id, $code), 'attempts' => 0,
                'expires_at' => now()->addSeconds(config('villager.otp_lifetime_seconds')),
                'last_sent_at' => now(), 'consumed_at' => null, 'updated_at' => now(),
            ]);

            return [
                'challenge_id' => $id,
                'expires_in' => config('villager.otp_lifetime_seconds'),
                'resend_after' => config('villager.otp_resend_seconds'),
                'local_code' => $code,
            ];
        });
    }

    public function verify(string $id, string $code, VillagerSession $sessions): string
    {
        abort_unless(app()->environment('local', 'testing') && config('villager.otp_driver') === 'local', 503, 'SMS verification is not configured yet. Please try again later.');

        $token = DB::transaction(function () use ($id, $code, $sessions): ?string {
            $challenge = DB::table('villager_otp_challenges')->where('id', $id)->lockForUpdate()->first();
            if (! $challenge || $challenge->consumed_at !== null || now()->greaterThanOrEqualTo($challenge->expires_at) || $challenge->attempts >= config('villager.otp_max_attempts')) {
                return null;
            }
            if (! hash_equals($challenge->code_hash, $this->hash($id, $code))) {
                DB::table('villager_otp_challenges')->where('id', $id)->update([
                    'attempts' => $challenge->attempts + 1, 'updated_at' => now(),
                ]);

                return null;
            }
            DB::table('villager_otp_challenges')->where('id', $id)->update(['consumed_at' => now(), 'updated_at' => now()]);

            return $sessions->issue($challenge->phone);
        });
        if ($token === null) {
            throw ValidationException::withMessages(['code' => 'The code is incorrect or expired. Request another code if needed.']);
        }

        return $token;
    }

    private function hash(string $id, string $code): string
    {
        return hash_hmac('sha256', $id.$code, config('app.key'));
    }
}
