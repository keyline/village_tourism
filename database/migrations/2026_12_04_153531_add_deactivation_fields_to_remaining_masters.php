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
        foreach (['states', 'talukas', 'accommodation_types', 'offering_types'] as $tableName) {
            Schema::table($tableName, function (Blueprint $table) {
                $table->string('status')->default('active')->index();
                $table->timestamp('disabled_at')->nullable();
                $table->foreignId('disabled_by')->nullable()->constrained('users')->nullOnDelete();
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        foreach (['offering_types', 'accommodation_types', 'talukas', 'states'] as $tableName) {
            Schema::table($tableName, function (Blueprint $table) {
                $table->dropConstrainedForeignId('disabled_by');
                $table->dropColumn(['status', 'disabled_at']);
            });
        }
    }
};
