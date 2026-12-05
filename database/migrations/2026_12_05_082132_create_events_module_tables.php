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
        Schema::create('events', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->string('name', 150);
            $table->text('description');
            $table->json('types');
            $table->string('time_mode', 8);
            $table->date('from_date')->nullable();
            $table->date('to_date')->nullable();
            $table->unsignedTinyInteger('from_month')->nullable();
            $table->unsignedTinyInteger('to_month')->nullable();
            $table->string('contact_number', 25)->nullable();
            $table->string('email', 254)->nullable();
            $table->string('website', 2048)->nullable();
            $table->string('status', 16)->default('pending');
            $table->unsignedInteger('version')->default(1);
            $table->foreignId('created_by')->constrained('users')->restrictOnDelete();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->foreignId('deactivated_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('deactivated_at')->nullable();
            $table->timestamps();
            $table->index(['status', 'id']);
        });

        Schema::create('event_village', function (Blueprint $table): void {
            $table->foreignId('event_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->primary(['event_id', 'village_id']);
        });

        Schema::create('event_reviews', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('event_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('version');
            $table->string('decision', 16);
            $table->foreignId('reviewed_by')->constrained('users')->restrictOnDelete();
            $table->timestamp('created_at');
            $table->unique(['event_id', 'version']);
        });

        Schema::create('event_photos', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('event_id')->constrained()->cascadeOnDelete();
            $table->string('path');
            $table->string('thumbnail_path');
            $table->string('mime_type', 30);
            $table->string('description', 200)->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('event_photos');
        Schema::dropIfExists('event_reviews');
        Schema::dropIfExists('event_village');
        Schema::dropIfExists('events');
    }
};
