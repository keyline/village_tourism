<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('villager_profiles', function (Blueprint $table): void {
            $table->softDeletes();
            $table->foreignId('removed_by')->nullable()->constrained('users')->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('villager_profiles', function (Blueprint $table): void {
            $table->dropForeign(['removed_by']);
            $table->dropColumn('removed_by');
            $table->dropSoftDeletes();
        });
    }
};
