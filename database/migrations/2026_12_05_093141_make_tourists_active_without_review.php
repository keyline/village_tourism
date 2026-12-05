<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        DB::table('users')->where('role', 'tourist')->whereIn('id', DB::table('tourist_profiles')->where('status', '!=', 'deactivated')->select('user_id'))->update(['is_active' => true]);
        DB::table('tourist_profiles')->where('status', '!=', 'deactivated')->update(['status' => 'active']);
        Schema::table('tourist_profiles', function (Blueprint $table): void {
            $table->string('status', 16)->default('active')->change();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('tourist_profiles', function (Blueprint $table): void {
            $table->string('status', 16)->default('pending')->change();
        });
    }
};
