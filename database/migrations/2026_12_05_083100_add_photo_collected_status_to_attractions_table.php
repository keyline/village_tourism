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
        Schema::table('attractions', function (Blueprint $table): void {
            $table->unsignedTinyInteger('photo_collected_status')->default(0);
        });

        DB::table('attractions')->whereExists(function ($query): void {
            $query->selectRaw('1')->from('attraction_photos')->whereColumn('attraction_photos.attraction_id', 'attractions.id');
        })->update(['photo_collected_status' => 1]);
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('attractions', function (Blueprint $table): void {
            $table->dropColumn('photo_collected_status');
        });
    }
};
