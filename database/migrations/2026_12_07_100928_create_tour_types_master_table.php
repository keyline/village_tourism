<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tour_types', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 100)->unique();
            $table->string('status', 16)->default('active')->index();
            $table->timestamp('disabled_at')->nullable();
            $table->foreignId('disabled_by')->nullable()->constrained('users')->nullOnDelete();
        });

        DB::table('tour_types')->insert(array_map(fn (string $name): array => ['name' => $name], ['Cultural', 'Natural', 'Craft']));
        DB::table('tours')->select(['id', 'types'])->orderBy('id')->chunkById(500, function ($tours): void {
            foreach ($tours as $tour) {
                foreach (json_decode($tour->types, true, 512, JSON_THROW_ON_ERROR) as $name) {
                    if (is_string($name) && $name !== '' && mb_strlen($name) <= 100) {
                        DB::table('tour_types')->insertOrIgnore(['name' => $name]);
                    }
                }
            }
        });
    }

    public function down(): void
    {
        if (DB::table('tour_types')->whereNotIn('name', ['Cultural', 'Natural', 'Craft'])->exists()) {
            throw new RuntimeException('Remove custom tour types before rolling back this migration.');
        }
        Schema::dropIfExists('tour_types');
    }
};
