<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('enquiries', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('tourist_profile_id')->constrained()->restrictOnDelete();
            $table->string('request_key', 32);
            $table->string('module', 32);
            $table->unsignedBigInteger('content_id');
            $table->string('listing_name', 150);
            $table->string('listing_location', 500);
            $table->string('name', 80);
            $table->string('email', 254);
            $table->string('phone', 30)->nullable();
            $table->text('message');
            $table->string('status', 16)->default('pending');
            $table->timestamps();
            $table->unique(['tourist_profile_id', 'request_key']);
            $table->index(['tourist_profile_id', 'id']);
        });
        Schema::create('enquiry_villager_profile', function (Blueprint $table): void {
            $table->foreignId('enquiry_id')->constrained()->cascadeOnDelete();
            $table->foreignId('villager_profile_id')->constrained()->restrictOnDelete();
            $table->primary(['enquiry_id', 'villager_profile_id']);
            $table->index(['villager_profile_id', 'enquiry_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('enquiry_villager_profile');
        Schema::dropIfExists('enquiries');
    }
};
