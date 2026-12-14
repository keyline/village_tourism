<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('app_contact_settings', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 100)->default('SETU team');
            $table->string('email')->nullable();
            $table->string('phone', 30)->nullable();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('app_contact_settings');
    }
};
