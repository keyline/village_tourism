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
        Schema::create('local_business_offering_type', function (Blueprint $table): void {
            $table->foreignId('local_business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('offering_type_id')->constrained()->restrictOnDelete();
            $table->primary(['local_business_id', 'offering_type_id']);
        });

        DB::table('local_businesses')->orderBy('id')->chunkById(500, function ($businesses): void {
            DB::table('local_business_offering_type')->insert($businesses->map(fn ($business): array => [
                'local_business_id' => $business->id,
                'offering_type_id' => $business->offering_type_id,
            ])->all());
        });

        Schema::table('local_businesses', function (Blueprint $table): void {
            $table->dropForeign(['offering_type_id']);
            $table->dropColumn('offering_type_id');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('local_businesses', function (Blueprint $table): void {
            $table->foreignId('offering_type_id')->nullable()->constrained()->restrictOnDelete();
        });

        DB::table('local_businesses')->orderBy('id')->chunkById(500, function ($businesses): void {
            foreach ($businesses as $business) {
                DB::table('local_businesses')->where('id', $business->id)->update([
                    'offering_type_id' => DB::table('local_business_offering_type')->where('local_business_id', $business->id)->orderBy('offering_type_id')->value('offering_type_id'),
                ]);
            }
        });

        Schema::dropIfExists('local_business_offering_type');
    }
};
