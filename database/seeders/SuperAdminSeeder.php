<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class SuperAdminSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $password = config('admin.initial_password');

        if (! is_string($password) || $password === '') {
            throw new RuntimeException('Set SUPER_ADMIN_PASSWORD before seeding the Super Admin.');
        }

        DB::transaction(function () use ($password): void {
            $email = config('admin.initial_email');
            $otherAdmin = User::query()->where('role', 'super_admin')->where('email', '!=', $email)->exists();

            if ($otherAdmin) {
                throw new RuntimeException('A different Super Admin account already exists.');
            }

            $admin = User::query()->firstOrNew(['email' => $email]);
            $admin->name = 'Alolika';
            $admin->role = 'super_admin';
            $admin->is_active = true;
            $admin->password = $password;
            $admin->email_verified_at = now();
            $admin->save();
        });
    }
}
