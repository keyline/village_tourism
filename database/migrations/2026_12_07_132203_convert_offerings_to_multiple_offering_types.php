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
        Schema::create('offering_offering_type', function (Blueprint $table): void {
            $table->foreignId('offering_id')->constrained()->cascadeOnDelete();
            $table->foreignId('offering_type_id')->constrained()->restrictOnDelete();
            $table->primary(['offering_id', 'offering_type_id']);
        });

        DB::table('offerings')->orderBy('id')->chunkById(500, function ($offerings): void {
            DB::table('offering_offering_type')->insert($offerings->map(fn ($offering): array => [
                'offering_id' => $offering->id,
                'offering_type_id' => $offering->offering_type_id,
            ])->all());
        });

        Schema::table('offerings', function (Blueprint $table): void {
            $table->dropForeign(['offering_type_id']);
            $table->dropColumn('offering_type_id');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('offerings', function (Blueprint $table): void {
            $table->foreignId('offering_type_id')->nullable()->constrained()->restrictOnDelete();
        });

        DB::table('offerings')->orderBy('id')->chunkById(500, function ($offerings): void {
            foreach ($offerings as $offering) {
                DB::table('offerings')->where('id', $offering->id)->update([
                    'offering_type_id' => DB::table('offering_offering_type')->where('offering_id', $offering->id)->orderBy('offering_type_id')->value('offering_type_id'),
                ]);
            }
        });

        Schema::dropIfExists('offering_offering_type');
    }
};
