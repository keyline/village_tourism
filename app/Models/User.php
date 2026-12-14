<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Facades\DB;

#[Fillable(['name', 'email', 'password'])]
#[Hidden(['password', 'remember_token', 'admin_otp_code', 'admin_otp_expires_at'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasFactory, Notifiable;

    protected $attributes = ['admin_token_version' => 0];

    public function villagerProfile(): HasOne
    {
        return $this->hasOne(VillagerProfile::class);
    }

    protected static function booted(): void
    {
        static::updating(function (User $user): void {
            if ($user->role === 'super_admin' || $user->getOriginal('role') === 'super_admin') {
                if ($user->isDirty(['password', 'role', 'is_active'])) {
                    $user->admin_token_version++;
                }
            }
        });

        static::updated(function (User $user): void {
            if ($user->wasChanged('admin_token_version')) {
                DB::table('admin_refresh_tokens')->where('user_id', $user->id)->whereNull('revoked_at')->update(['revoked_at' => now()]);
            }
        });
    }

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'is_active' => 'boolean',
            'locked_until' => 'datetime',
            'admin_token_version' => 'integer',
        ];
    }
}
