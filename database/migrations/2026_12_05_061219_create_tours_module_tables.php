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
        Schema::create('tours', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->string('name', 150);
            $table->string('short_description', 500);
            $table->text('description');
            $table->json('types');
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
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

        Schema::create('tour_village', function (Blueprint $table): void {
            $table->foreignId('tour_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->primary(['tour_id', 'village_id']);
        });

        Schema::create('community_tour', function (Blueprint $table): void {
            $table->foreignId('tour_id')->constrained()->cascadeOnDelete();
            $table->foreignId('community_id')->constrained()->restrictOnDelete();
            $table->primary(['tour_id', 'community_id']);
        });

        Schema::create('tour_reviews', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('tour_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('version');
            $table->string('decision', 16);
            $table->foreignId('reviewed_by')->constrained('users')->restrictOnDelete();
            $table->timestamp('created_at');
            $table->unique(['tour_id', 'version']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('tour_reviews');
        Schema::dropIfExists('community_tour');
        Schema::dropIfExists('tour_village');
        Schema::dropIfExists('tours');
    }
};
