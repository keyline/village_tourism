<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('villager_profiles', function (Blueprint $table): void {
            $table->timestamp('submitted_at')->nullable();
        });
        DB::table('villager_profiles')->update(['submitted_at' => DB::raw('created_at')]);
    }

    public function down(): void
    {
        Schema::table('villager_profiles', function (Blueprint $table): void {
            $table->dropColumn('submitted_at');
        });
    }
};
