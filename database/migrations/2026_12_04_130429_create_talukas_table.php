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
        Schema::table('districts', function (Blueprint $table) {
            $table->unique(['id', 'state_id']);
        });

        Schema::create('talukas', function (Blueprint $table) {
            $table->id();
            $table->foreignId('state_id')->constrained()->restrictOnDelete();
            $table->foreignId('district_id');
            $table->string('name', 150);
            $table->timestamps();
            $table->unique(['district_id', 'name']);
            $table->foreign(['district_id', 'state_id'])->references(['id', 'state_id'])->on('districts')->onUpdate('restrict')->onDelete('restrict');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('talukas');

        Schema::table('districts', function (Blueprint $table) {
            $table->dropUnique(['id', 'state_id']);
        });
    }
};
