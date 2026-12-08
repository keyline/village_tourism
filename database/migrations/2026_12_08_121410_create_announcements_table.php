<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('announcements', function (Blueprint $table): void {
            $table->id();
            $table->string('title', 150);
            $table->text('message');
            $table->string('priority', 16);
            $table->string('target_audience', 32);
            $table->string('sending_type', 16);
            $table->foreignId('state_id')->nullable()->constrained()->restrictOnDelete();
            $table->foreignId('district_id')->nullable()->constrained()->restrictOnDelete();
            $table->foreignId('event_id')->nullable()->constrained()->nullOnDelete();
            $table->timestamp('starts_at');
            $table->timestamp('ends_at')->nullable();
            $table->timestamp('expires_at');
            $table->foreignId('created_by')->constrained('users')->restrictOnDelete();
            $table->timestamps();
            $table->index(['starts_at', 'expires_at']);
        });

        Schema::create('announcement_village', function (Blueprint $table): void {
            $table->foreignId('announcement_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->primary(['announcement_id', 'village_id']);
        });

        Schema::create('announcement_villager_profile', function (Blueprint $table): void {
            $table->foreignId('announcement_id')->constrained()->cascadeOnDelete();
            $table->foreignId('villager_profile_id')->constrained()->restrictOnDelete();
            $table->primary(['announcement_id', 'villager_profile_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('announcement_villager_profile');
        Schema::dropIfExists('announcement_village');
        Schema::dropIfExists('announcements');
    }
};
