<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        foreach (['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local_businesses'] as $tableName) {
            Schema::table($tableName, function (Blueprint $table): void {
                $table->string('youtube_video_url', 2048)->nullable();
            });
        }
    }

    public function down(): void
    {
        foreach (['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local_businesses'] as $tableName) {
            Schema::table($tableName, function (Blueprint $table): void {
                $table->dropColumn('youtube_video_url');
            });
        }
    }
};
