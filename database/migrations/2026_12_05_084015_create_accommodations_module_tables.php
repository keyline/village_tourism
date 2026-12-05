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
        Schema::create('accommodations', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->foreignId('accommodation_type_id')->constrained()->restrictOnDelete();
            $table->foreignId('taluka_id')->constrained()->restrictOnDelete();
            $table->string('name', 150);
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

        Schema::create('accommodation_contacts', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('accommodation_id')->constrained()->cascadeOnDelete();
            $table->string('number', 25);
            $table->unique(['accommodation_id', 'number']);
        });

        Schema::create('accommodation_reviews', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('accommodation_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('version');
            $table->string('decision', 16);
            $table->foreignId('reviewed_by')->constrained('users')->restrictOnDelete();
            $table->timestamp('created_at');
            $table->unique(['accommodation_id', 'version']);
        });

        Schema::create('accommodation_photos', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('accommodation_id')->constrained()->cascadeOnDelete();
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
        Schema::dropIfExists('accommodation_photos');
        Schema::dropIfExists('accommodation_reviews');
        Schema::dropIfExists('accommodation_contacts');
        Schema::dropIfExists('accommodations');
    }
};
