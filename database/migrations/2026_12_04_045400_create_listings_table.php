<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('listings', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('villager_profile_id')->constrained()->restrictOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->string('type', 20);
            $table->string('title', 80);
            $table->text('description');
            $table->unsignedInteger('price');
            $table->string('price_unit', 16);
            $table->json('photos');
            $table->dateTime('event_date')->nullable();
            $table->dateTime('event_end_date')->nullable();
            $table->string('event_venue', 160)->nullable();
            $table->string('status', 16)->default('pending')->index();
            $table->unsignedInteger('submission_version')->default(1);
            $table->text('rejection_reason')->nullable();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->timestamp('submitted_at')->nullable();
            $table->timestamps();
            $table->index(['villager_profile_id', 'updated_at', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('listings');
    }
};
