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
        Schema::create('event_types', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 100)->unique();
            $table->string('status', 16)->default('active')->index();
            $table->timestamp('disabled_at')->nullable();
            $table->foreignId('disabled_by')->nullable()->constrained('users')->nullOnDelete();
        });

        $defaults = ['Festival', 'Exibit', 'Fair', 'Cultural Event', 'Other'];
        DB::table('event_types')->insert(array_map(fn (string $name): array => ['name' => $name], $defaults));
        DB::table('events')->select(['id', 'types'])->orderBy('id')->chunkById(500, function ($events): void {
            foreach ($events as $event) {
                foreach (json_decode($event->types, true, 512, JSON_THROW_ON_ERROR) as $name) {
                    if (is_string($name) && $name !== '' && mb_strlen($name) <= 100) {
                        DB::table('event_types')->insertOrIgnore(['name' => $name]);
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
        if (DB::table('event_types')->whereNotIn('name', ['Festival', 'Exibit', 'Fair', 'Cultural Event', 'Other'])->exists()) {
            throw new RuntimeException('Remove custom event types before rolling back this migration.');
        }
        Schema::dropIfExists('event_types');
    }
};
