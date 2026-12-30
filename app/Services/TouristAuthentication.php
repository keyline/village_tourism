<?php

namespace App\Services;

use App\Mail\TouristSignInCode;
use App\Models\TouristProfile;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class TouristAuthentication
{
    /** @return array<string, mixed> */
    public function requestCode(string $email): array
    {
        $local = config('tourist.otp_delivery') === 'local';
        abort_if($local && ! app()->environment('local', 'testing'), 503, 'Email verification is unavailable.');
        abort_unless($local || (config('tourist.otp_delivery') === 'mail' && ! in_array(config('mail.default'), ['log', 'array'], true)), 503, 'Email verification is unavailable.');

        return DB::transaction(function () use ($email, $local): array {
            DB::table('tourist_otp_challenges')->insertOrIgnore([
                'email' => $email, 'id' => (string) Str::uuid(), 'code_hash' => '',
                'expires_at' => now(), 'created_at' => now(), 'updated_at' => now(),
            ]);
            $previous = DB::table('tourist_otp_challenges')->where('email', $email)->lockForUpdate()->first();
            abort_if($previous->last_sent_at && now()->lessThan(Carbon::parse($previous->last_sent_at)->addSeconds(config('tourist.otp_resend_seconds'))), 429, 'Please wait before requesting another code.');
            $id = (string) Str::uuid();
            $code = (string) random_int(100000, 999999);
            DB::table('tourist_otp_challenges')->where('email', $email)->update([
                'id' => $id, 'code_hash' => $this->hash($id, $code), 'attempts' => 0,
                'expires_at' => now()->addSeconds(config('tourist.otp_lifetime_seconds')),
                'last_sent_at' => now(), 'consumed_at' => null, 'updated_at' => now(),
            ]);
            if (! $local) {
                try {
                    Mail::to($email)->send(new TouristSignInCode($code));
                } catch (\Throwable $exception) {
                    report($exception);
                    abort(503, 'Could not send your code. Please try again later.');
                }
            }

            return ['challenge_id' => $id, 'expires_in' => config('tourist.otp_lifetime_seconds'),
                'resend_after' => config('tourist.otp_resend_seconds'), ...($local ? ['local_code' => $code] : [])];
        }, 3);
    }

    /** @return array{token: string, profile: TouristProfile} */
    public function verify(string $id, string $code): array
    {
        abort_if(config('tourist.otp_delivery') === 'local' && ! app()->environment('local', 'testing'), 503, 'Email verification is unavailable.');
        $result = DB::transaction(function () use ($id, $code): ?array {
            $challenge = DB::table('tourist_otp_challenges')->where('id', $id)->lockForUpdate()->first();
            if (! $challenge || $challenge->consumed_at || now()->greaterThanOrEqualTo($challenge->expires_at) || $challenge->attempts >= config('tourist.otp_max_attempts')) {
                return null;
            }
            if (! hash_equals($challenge->code_hash, $this->hash($id, $code))) {
                DB::table('tourist_otp_challenges')->where('id', $id)->increment('attempts');

                return null;
            }
            $user = User::query()->where('email', $challenge->email)->lockForUpdate()->first();
            if ($user && $user->role !== 'tourist') {
                abort(403, $user->role === 'villager'
                    ? 'This email is registered as an Enterprise. Use a different email for Tourist sign-in.'
                    : 'This email is registered for another account type. Use a different email for Tourist sign-in.');
            }
            abort_if($user && ! $user->is_active, 403, 'This tourist account is unavailable. Please contact the SETU team.');
            if (! $user) {
                $user = User::query()->create(['name' => '', 'email' => $challenge->email, 'password' => Str::random(64)]);
                $user->forceFill(['role' => 'tourist', 'is_active' => true])->save();
            }
            $profile = TouristProfile::query()->where('user_id', $user->id)->lockForUpdate()->first();
            abort_if($profile && $profile->status !== 'active', 403, 'This tourist account is unavailable. Please contact the SETU team.');
            if (! $profile) {
                $profile = new TouristProfile;
                $profile->fill(['user_id' => $user->id, 'phone' => '', 'address' => '']);
                $profile->forceFill(['created_by' => $user->id, 'status' => 'active'])->save();
                $profile->refresh();
            }
            $user->forceFill(['email_verified_at' => now()])->save();
            DB::table('tourist_otp_challenges')->where('id', $id)->update(['consumed_at' => now(), 'updated_at' => now()]);
            $token = bin2hex(random_bytes(32));
            DB::table('tourist_sessions')->where('user_id', $user->id)->delete();
            DB::table('tourist_sessions')->insert(['token_hash' => hash('sha256', $token), 'user_id' => $user->id,
                'email' => $user->email, 'expires_at' => now()->addHours(config('tourist.session_lifetime_hours')), 'created_at' => now(), 'updated_at' => now()]);
            $profile->setRelation('user', $user);

            return ['token' => $token, 'profile' => $profile];
        }, 3);
        if ($result === null) {
            throw ValidationException::withMessages(['code' => 'The code is incorrect or expired. Request another code if needed.']);
        }

        return $result;
    }

    private function hash(string $id, string $code): string
    {
        return hash_hmac('sha256', $id.$code, config('app.key'));
    }
}
