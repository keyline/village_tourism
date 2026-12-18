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
        Schema::table('local_businesses', function (Blueprint $table) {
            $table->string('contact_person', 150)->nullable()->change();
            $table->string('contact_number', 30)->nullable()->change();
            $table->text('description')->nullable()->change();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        DB::table('local_businesses')->whereNull('contact_person')->update(['contact_person' => '']);
        DB::table('local_businesses')->whereNull('contact_number')->update(['contact_number' => '']);
        DB::table('local_businesses')->whereNull('description')->update(['description' => '']);

        Schema::table('local_businesses', function (Blueprint $table) {
            $table->string('contact_person', 150)->nullable(false)->change();
            $table->string('contact_number', 30)->nullable(false)->change();
            $table->text('description')->nullable(false)->change();
        });
    }
};
