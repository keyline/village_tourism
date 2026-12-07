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
        Schema::create('attraction_types', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 100)->unique();
            $table->string('status', 16)->default('active')->index();
            $table->timestamp('disabled_at')->nullable();
            $table->foreignId('disabled_by')->nullable()->constrained('users')->nullOnDelete();
        });

        $defaults = [
            'Natural Heritage', 'Cultural Heritage', 'Museum', 'Cultural Heritage Area',
            'Historical Heritage', 'Religious Heritage', 'Built Heritage',
            'Intangible Cultural Heritage', 'Living Craft Heritage',
        ];
        DB::table('attraction_types')->insert(array_map(fn (string $name): array => ['name' => $name], $defaults));
        DB::table('attractions')->select(['id', 'types'])->orderBy('id')->chunkById(500, function ($attractions): void {
            foreach ($attractions as $attraction) {
                foreach (json_decode($attraction->types, true, 512, JSON_THROW_ON_ERROR) as $name) {
                    if (is_string($name) && $name !== '' && mb_strlen($name) <= 100) {
                        DB::table('attraction_types')->insertOrIgnore(['name' => $name]);
                    }
                }
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (DB::table('attraction_types')->whereNotIn('name', [
            'Natural Heritage', 'Cultural Heritage', 'Museum', 'Cultural Heritage Area',
            'Historical Heritage', 'Religious Heritage', 'Built Heritage',
            'Intangible Cultural Heritage', 'Living Craft Heritage',
        ])->exists()) {
            throw new RuntimeException('Remove custom attraction types before rolling back this migration.');
        }
        Schema::dropIfExists('attraction_types');
    }
};
