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
        Schema::table('accommodations', function (Blueprint $table) {
            $table->foreignId('taluka_id')->nullable()->change();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (DB::table('accommodations')->whereNull('taluka_id')->exists()) {
            throw new RuntimeException('Assign a Taluka/Block to every accommodation before rolling back this migration.');
        }

        Schema::table('accommodations', function (Blueprint $table) {
            $table->foreignId('taluka_id')->nullable(false)->change();
        });
    }
};
