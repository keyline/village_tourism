<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        foreach (['tour', 'attraction', 'event', 'accommodation', 'offering', 'local_business'] as $content) {
            Schema::create($content.'_villager_profile', function (Blueprint $table) use ($content): void {
                $table->foreignId($content.'_id')->constrained($content === 'local_business' ? 'local_businesses' : $content.'s')->cascadeOnDelete();
                $table->foreignId('villager_profile_id')->constrained()->cascadeOnDelete();
                $table->primary([$content.'_id', 'villager_profile_id']);
            });
        }

        Schema::create('accommodation_village', function (Blueprint $table): void {
            $table->foreignId('accommodation_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->primary(['accommodation_id', 'village_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('accommodation_village');
        foreach (['tour', 'attraction', 'event', 'accommodation', 'offering', 'local_business'] as $content) {
            Schema::dropIfExists($content.'_villager_profile');
        }
    }
};
