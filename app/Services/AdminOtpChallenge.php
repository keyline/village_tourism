<?php

namespace App\Services;

use App\Mail\AdminVerificationCode;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use stdClass;

class AdminOtpChallenge
{
    public const LIFETIME_SECONDS = 120;

    public function usesLocalPreview(): bool
    {
        return app()->environment('local', 'testing') && config('admin.otp_delivery') === 'local';
    }

    public function usesDatabasePreview(): bool
    {
        return app()->environment('local', 'testing') && config('admin.otp_database_preview');
    }

    public function usesDatabaseOnlyPreview(): bool
    {
        return $this->usesDatabasePreview() && in_array(config('mail.default'), ['log', 'array'], true);
    }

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

        if ($this->usesDatabasePreview()) {
            DB::table('users')->where('id', $admin->id)->where('role', 'super_admin')->update([
                'admin_otp_code' => $code,
                'admin_otp_expires_at' => now()->addSeconds(self::LIFETIME_SECONDS),
            ]);
        }

        return ['id' => $id, 'code' => $code];
    }

    public function hash(string $id, string $code): string
    {
        return hash_hmac('sha256', $id.$code, config('app.key'));
    }

    public function send(User $admin, string $code): void
    {
        if ($this->usesLocalPreview() || $this->usesDatabaseOnlyPreview()) {
            return;
        }

        Mail::to($admin->email)->send(new AdminVerificationCode($code, $admin->name));
    }

    public function clearDatabasePreview(int $adminId, ?string $code = null): void
    {
        DB::table('users')->where('id', $adminId)->when($code !== null, fn ($query) => $query->where('admin_otp_code', $code))->update([
            'admin_otp_code' => null,
            'admin_otp_expires_at' => null,
        ]);
    }

    private function newCode(?stdClass $previous): string
    {
        if ($previous === null && $this->usesLocalPreview()) {
            return config('admin.local_otp');
        }

        do {
            $code = (string) random_int(100000, 999999);
        } while (($previous && hash_equals($previous->code_hash, $this->hash($previous->id, $code)))
            || ($this->usesLocalPreview() && $code === config('admin.local_otp')));

        return $code;
    }
}
