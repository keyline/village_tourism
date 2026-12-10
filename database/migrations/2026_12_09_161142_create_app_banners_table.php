<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('app_banners', function (Blueprint $table): void {
            $table->id();
            $table->string('eyebrow', 40)->nullable();
            $table->string('title', 80);
            $table->string('tagline', 140)->nullable();
            $table->string('button_text', 40);
            $table->string('destination', 32);
            $table->string('image_path');
            $table->string('status', 16)->default('active');
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->unsignedInteger('version')->default(1);
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('updated_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->index(['status', 'sort_order', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('app_banners');
    }
};
