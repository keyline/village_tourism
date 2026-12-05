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
            $table->text('address')->nullable()->change();
            $table->string('villager_type', 20)->nullable();
            $table->string('guide_type', 100)->nullable();
            $table->string('other_type', 100)->nullable();
        });

        Schema::create('village_villager_profile', function (Blueprint $table) {
            $table->foreignId('villager_profile_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->primary(['villager_profile_id', 'village_id']);
        });

        DB::table('villager_profiles')->select(['id', 'village_id'])->orderBy('id')->chunk(500, function ($profiles): void {
            DB::table('village_villager_profile')->insert($profiles->map(fn ($profile): array => [
                'villager_profile_id' => $profile->id,
                'village_id' => $profile->village_id,
            ])->all());
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (DB::table('villager_profiles')->whereNull('address')->exists()) {
            throw new RuntimeException('Add addresses to admin-created villagers before rolling back this migration.');
        }

        Schema::dropIfExists('village_villager_profile');
        Schema::table('villager_profiles', function (Blueprint $table) {
            $table->dropColumn(['villager_type', 'guide_type', 'other_type']);
            $table->text('address')->nullable(false)->change();
        });
    }
};
