<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;

class VillagerSession
{
    public function issue(string $phone): string
    {
        $token = app(VillagerToken::class)->issue($phone);
        DB::table('villager_sessions')->where('phone', $phone)->delete();
        DB::table('villager_sessions')->insert([
            'token_hash' => hash('sha256', $token),
            'phone' => $phone,
            'expires_at' => now()->addHours(config('villager.session_lifetime_hours')),
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        return $token;
    }
}
