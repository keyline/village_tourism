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
        Schema::table('villager_profiles', function (Blueprint $table) {
            $table->foreignId('state_id')->nullable()->constrained()->restrictOnDelete();
            $table->foreignId('district_id')->nullable()->constrained()->restrictOnDelete();
            $table->foreignId('village_id')->nullable()->change();
        });

        DB::table('villager_profiles')->whereNotNull('village_id')->select(['id', 'village_id'])->orderBy('id')->chunkById(500, function ($profiles): void {
            $villages = DB::table('villages')->whereIn('id', $profiles->pluck('village_id'))->get(['id', 'state_id', 'district_id'])->keyBy('id');
            foreach ($profiles as $profile) {
                $village = $villages->get($profile->village_id);
                if ($village) {
                    DB::table('villager_profiles')->where('id', $profile->id)->update(['state_id' => $village->state_id, 'district_id' => $village->district_id]);
                }
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (DB::table('villager_profiles')->whereNull('village_id')->exists()) {
            throw new RuntimeException('Assign a village to every villager before rolling back.');
        }
        Schema::table('villager_profiles', function (Blueprint $table) {
            $table->dropConstrainedForeignId('state_id');
            $table->dropConstrainedForeignId('district_id');
            $table->foreignId('village_id')->nullable(false)->change();
        });
    }
};
