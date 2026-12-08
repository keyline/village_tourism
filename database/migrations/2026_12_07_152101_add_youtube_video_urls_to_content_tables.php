<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const TABLES = ['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local_businesses'];

    public function up(): void
    {
        foreach (self::TABLES as $name) {
            Schema::table($name, function (Blueprint $table): void {
                $table->json('youtube_video_urls')->nullable();
            });
            DB::table($name)->whereNotNull('youtube_video_url')->where('youtube_video_url', '!=', '')
                ->orderBy('id')->chunkById(200, function ($records) use ($name): void {
                    foreach ($records as $record) {
                        DB::table($name)->where('id', $record->id)->update(['youtube_video_urls' => json_encode([$record->youtube_video_url], JSON_THROW_ON_ERROR)]);
                    }
                });
        }
    }

    public function down(): void
    {
        // Rolling back removes the new lists; the original single-link column stays intact.
        foreach (self::TABLES as $name) {
            Schema::table($name, function (Blueprint $table): void {
                $table->dropColumn('youtube_video_urls');
            });
        }
    }
};
