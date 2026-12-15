<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('app_update_settings', function (Blueprint $table): void {
            $table->id();
            $table->string('android_minimum_version', 17)->nullable();
            $table->string('ios_minimum_version', 17)->nullable();
            $table->string('android_store_url', 2048)->nullable();
            $table->string('ios_store_url', 2048)->nullable();
            $table->unsignedInteger('revision')->default(0);
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('app_update_settings');
    }
};
