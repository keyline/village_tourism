<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        foreach (['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local_businesses'] as $name) {
            Schema::table($name, function (Blueprint $table): void {
                $table->softDeletes();
            });
        }
    }

    /** Dropping these timestamps also removes the history of which listings were deleted. */
    public function down(): void
    {
        foreach (['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local_businesses'] as $name) {
            Schema::table($name, function (Blueprint $table): void {
                $table->dropSoftDeletes();
            });
        }
    }
};
