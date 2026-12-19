<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('app_banners', function (Blueprint $table): void {
            $table->foreignId('state_id')->nullable()->after('destination')->constrained('states')->restrictOnDelete();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('app_banners', function (Blueprint $table): void {
            $table->dropConstrainedForeignId('state_id');
        });
    }
};
