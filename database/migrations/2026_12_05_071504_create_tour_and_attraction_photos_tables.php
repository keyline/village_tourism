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
        foreach (['tour_photos' => 'tour_id', 'attraction_photos' => 'attraction_id'] as $name => $foreignKey) {
            Schema::create($name, function (Blueprint $table) use ($foreignKey): void {
                $table->id();
                $table->foreignId($foreignKey)->constrained()->cascadeOnDelete();
                $table->string('path');
                $table->string('thumbnail_path');
                $table->string('mime_type', 30);
                $table->string('description', 200)->nullable();
                $table->timestamps();
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('attraction_photos');
        Schema::dropIfExists('tour_photos');
    }
};
