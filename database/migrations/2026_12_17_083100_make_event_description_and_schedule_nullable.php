<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('events', function (Blueprint $table) {
            $table->text('description')->nullable()->change();
            $table->string('time_mode', 8)->nullable()->change();
        });
    }

    public function down(): void
    {
        DB::table('events')->whereNull('description')->update(['description' => '']);
        DB::table('events')->whereNull('time_mode')->update(['time_mode' => 'dates']);

        Schema::table('events', function (Blueprint $table) {
            $table->text('description')->nullable(false)->change();
            $table->string('time_mode', 8)->nullable(false)->change();
        });
    }
};
