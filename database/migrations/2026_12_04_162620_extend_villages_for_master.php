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
        Schema::table('villages', function (Blueprint $table) {
            $table->foreignId('state_id')->nullable()->constrained('states')->restrictOnDelete();
            $table->foreignId('district_id')->nullable()->constrained('districts')->restrictOnDelete();
            $table->foreignId('taluka_id')->nullable()->constrained('talukas')->restrictOnDelete();
            $table->string('location_type', 12)->nullable();
            $table->foreignId('headquarter_id')->nullable()->constrained('headquarters')->nullOnDelete();
            $table->decimal('hq_distance_km', 8, 2)->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->string('community', 500)->nullable();
            $table->string('short_description', 500)->nullable();
            $table->text('description')->nullable();
        });

        Schema::create('airport_village', function (Blueprint $table) {
            $table->foreignId('airport_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->cascadeOnDelete();
            $table->primary(['airport_id', 'village_id']);
        });

        Schema::create('rail_station_village', function (Blueprint $table) {
            $table->foreignId('rail_station_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->cascadeOnDelete();
            $table->primary(['rail_station_id', 'village_id']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('rail_station_village');
        Schema::dropIfExists('airport_village');

        Schema::table('villages', function (Blueprint $table) {
            $table->dropConstrainedForeignId('headquarter_id');
            $table->dropConstrainedForeignId('taluka_id');
            $table->dropConstrainedForeignId('district_id');
            $table->dropConstrainedForeignId('state_id');
            $table->dropColumn(['location_type', 'hq_distance_km', 'latitude', 'longitude', 'community', 'short_description', 'description']);
        });
    }
};
