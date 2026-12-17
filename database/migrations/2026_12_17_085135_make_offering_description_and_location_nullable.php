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
        Schema::table('offerings', function (Blueprint $table) {
            $table->text('description')->nullable()->change();
            $table->string('location_text', 255)->nullable()->change();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        DB::table('offerings')->whereNull('description')->update(['description' => '']);
        DB::table('offerings')->whereNull('location_text')->update(['location_text' => '']);

        Schema::table('offerings', function (Blueprint $table) {
            $table->text('description')->nullable(false)->change();
            $table->string('location_text', 255)->nullable(false)->change();
        });
    }
};
