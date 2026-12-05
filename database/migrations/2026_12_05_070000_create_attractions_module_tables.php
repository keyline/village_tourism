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
        Schema::create('attractions', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 150);
            $table->string('short_description', 500);
            $table->text('description');
            $table->json('types');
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

        Schema::create('attraction_village', function (Blueprint $table): void {
            $table->foreignId('attraction_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->primary(['attraction_id', 'village_id']);
        });

        Schema::create('attraction_reviews', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('attraction_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('version');
            $table->string('decision', 16);
            $table->foreignId('reviewed_by')->constrained('users')->restrictOnDelete();
            $table->timestamp('created_at');
            $table->unique(['attraction_id', 'version']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('attraction_reviews');
        Schema::dropIfExists('attraction_village');
        Schema::dropIfExists('attractions');
    }
};
