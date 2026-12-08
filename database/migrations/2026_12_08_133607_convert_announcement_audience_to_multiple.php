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
        Schema::table('announcements', function (Blueprint $table) {
            $table->json('target_audiences')->nullable();
        });

        DB::table('announcements')->select(['id', 'target_audience'])->orderBy('id')->chunkById(500, function ($announcements): void {
            foreach ($announcements as $announcement) {
                DB::table('announcements')->where('id', $announcement->id)->update([
                    'target_audiences' => json_encode([$announcement->target_audience], JSON_THROW_ON_ERROR),
                ]);
            }
        });

        Schema::table('announcements', function (Blueprint $table): void {
            $table->dropColumn('target_audience');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('announcements', function (Blueprint $table) {
            $table->string('target_audience', 32)->nullable();
        });

        DB::table('announcements')->select(['id', 'target_audiences'])->orderBy('id')->chunkById(500, function ($announcements): void {
            foreach ($announcements as $announcement) {
                DB::table('announcements')->where('id', $announcement->id)->update([
                    'target_audience' => json_decode($announcement->target_audiences, true, 512, JSON_THROW_ON_ERROR)[0] ?? 'all_users',
                ]);
            }
        });

        Schema::table('announcements', function (Blueprint $table): void {
            $table->dropColumn('target_audiences');
        });
    }
};
