<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('tourist_otp_challenges', function (Blueprint $table): void {
            $table->string('email', 254)->primary();
            $table->uuid('id')->unique();
            $table->string('code_hash', 64);
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->dateTime('expires_at');
            $table->dateTime('last_sent_at')->nullable();
            $table->dateTime('consumed_at')->nullable();
            $table->timestamps();
        });
        Schema::create('tourist_sessions', function (Blueprint $table): void {
            $table->string('token_hash', 64)->primary();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('email', 254);
            $table->dateTime('expires_at')->index();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('tourist_sessions');
        Schema::dropIfExists('tourist_otp_challenges');
    }
};
