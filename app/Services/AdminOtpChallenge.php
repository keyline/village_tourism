<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use stdClass;

class AdminOtpChallenge
{
    public const LIFETIME_SECONDS = 120;

    /** @return array{id: string, code: string} */
    public function create(User $admin, ?stdClass $previous = null): array
    {
        $code = $this->newCode($previous);
        $id = (string) Str::uuid();

        DB::table('admin_otp_challenges')->insert([
            'id' => $id,
            'user_id' => $admin->id,
            'code_hash' => $this->hash($id, $code),
            'expires_at' => now()->addSeconds(self::LIFETIME_SECONDS),
            'last_sent_at' => now(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        return ['id' => $id, 'code' => $code];
    }

    public function hash(string $id, string $code): string
    {
        return hash_hmac('sha256', $id.$code, config('app.key'));
    }

    public function send(User $admin, string $code): void
    {
        if (app()->environment('local', 'testing')) {
            return;
        }

        Mail::raw('Your '.config('app.name').' verification code is '.$code.'. It expires in 2 minutes.', function ($message) use ($admin): void {
            $message->to($admin->email)->subject(config('app.name').' verification code');
        });
    }

    private function newCode(?stdClass $previous): string
    {
        if ($previous === null && app()->environment('local', 'testing')) {
            return config('admin.local_otp');
        }

        do {
            $code = (string) random_int(100000, 999999);
        } while (($previous && hash_equals($previous->code_hash, $this->hash($previous->id, $code)))
            || (app()->environment('local', 'testing') && $code === config('admin.local_otp')));

        return $code;
    }
}
