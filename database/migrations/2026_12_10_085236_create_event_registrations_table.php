<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('event_registrations', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('tourist_profile_id')->constrained()->restrictOnDelete();
            $table->foreignId('event_id')->constrained()->restrictOnDelete();
            $table->string('event_name', 150);
            $table->string('event_location', 500);
            $table->date('event_from_date');
            $table->date('event_to_date');
            $table->string('name', 80);
            $table->string('email', 254);
            $table->string('phone', 30)->nullable();
            $table->timestamps();
            $table->unique(['tourist_profile_id', 'event_id']);
            $table->index(['tourist_profile_id', 'id']);
            $table->index(['event_id', 'id']);
        });
        Schema::create('event_registration_hosts', function (Blueprint $table): void {
            $table->foreignId('event_registration_id')->constrained()->cascadeOnDelete();
            $table->foreignId('villager_profile_id')->constrained()->restrictOnDelete();
            $table->primary(['event_registration_id', 'villager_profile_id']);
            $table->index(['villager_profile_id', 'event_registration_id'], 'event_registration_hosts_lookup');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('event_registration_hosts');
        Schema::dropIfExists('event_registrations');
    }
};
