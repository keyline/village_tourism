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
        Schema::create('districts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('state_id')->constrained()->restrictOnDelete();
            $table->string('name', 150);
            $table->text('by_road')->nullable();
            $table->string('short_description', 500)->nullable();
            $table->text('description')->nullable();
            $table->string('status')->default('active')->index();
            $table->timestamp('disabled_at')->nullable();
            $table->foreignId('disabled_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->unique(['state_id', 'name']);
        });

        Schema::create('airport_district', function (Blueprint $table) {
            $table->foreignId('airport_id')->constrained()->cascadeOnDelete();
            $table->foreignId('district_id')->constrained()->cascadeOnDelete();
            $table->primary(['airport_id', 'district_id']);
        });

        Schema::create('district_rail_station', function (Blueprint $table) {
            $table->foreignId('district_id')->constrained()->cascadeOnDelete();
            $table->foreignId('rail_station_id')->constrained()->cascadeOnDelete();
            $table->primary(['district_id', 'rail_station_id']);
        });

        Schema::create('district_headquarter', function (Blueprint $table) {
            $table->foreignId('district_id')->constrained()->cascadeOnDelete();
            $table->foreignId('headquarter_id')->constrained()->cascadeOnDelete();
            $table->primary(['district_id', 'headquarter_id']);
        });

        Schema::create('district_pins', function (Blueprint $table) {
            $table->id();
            $table->foreignId('district_id')->constrained()->cascadeOnDelete();
            $table->string('pin', 6);
            $table->unique(['district_id', 'pin']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('district_pins');
        Schema::dropIfExists('district_headquarter');
        Schema::dropIfExists('district_rail_station');
        Schema::dropIfExists('airport_district');
        Schema::dropIfExists('districts');
    }
};
