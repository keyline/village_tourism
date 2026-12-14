<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        foreach (['events', 'accommodations', 'offerings', 'local_businesses'] as $name) {
            if (! Schema::hasColumn($name, 'short_description')) {
                Schema::table($name, function (Blueprint $table): void {
                    $table->string('short_description', 500)->nullable();
                });
            }
        }
        if (! Schema::hasColumn('accommodations', 'description')) {
            Schema::table('accommodations', function (Blueprint $table): void {
                $table->text('description')->nullable();
            });
        }
    }

    public function down(): void
    {
        // Rolling back deletes descriptions entered into these newly added columns.
        Schema::table('accommodations', function (Blueprint $table): void {
            $table->dropColumn('description');
        });
        foreach (['events', 'accommodations', 'offerings', 'local_businesses'] as $name) {
            Schema::table($name, function (Blueprint $table): void {
                $table->dropColumn('short_description');
            });
        }
    }
};
