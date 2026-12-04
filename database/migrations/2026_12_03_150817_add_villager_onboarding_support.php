<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->string('email')->nullable()->change();
        });
        Schema::table('villager_profiles', function (Blueprint $table): void {
            $table->unique('phone');
            $table->unsignedInteger('submission_version')->default(1);
        });
        Schema::create('villager_otp_challenges', function (Blueprint $table): void {
            $table->string('phone', 10)->primary();
            $table->uuid('id')->unique();
            $table->string('code_hash', 64);
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->timestamp('expires_at');
            $table->timestamp('last_sent_at')->nullable();
            $table->timestamp('consumed_at')->nullable();
            $table->timestamps();
        });
        Schema::create('villager_sessions', function (Blueprint $table): void {
            $table->string('token_hash', 64)->primary();
            $table->string('phone', 10)->index();
            $table->timestamp('expires_at')->index();
            $table->timestamps();
        });
        Schema::create('villager_application_reviews', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('villager_profile_id')->constrained()->restrictOnDelete();
            $table->unsignedInteger('submission_version');
            $table->string('decision', 20);
            $table->text('reason')->nullable();
            $table->foreignId('reviewed_by')->constrained('users')->restrictOnDelete();
            $table->json('submitted_details');
            $table->timestamp('created_at');
            $table->unique(['villager_profile_id', 'submission_version'], 'villager_review_version_unique');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('villager_application_reviews');
        Schema::dropIfExists('villager_sessions');
        Schema::dropIfExists('villager_otp_challenges');
        Schema::table('villager_profiles', function (Blueprint $table): void {
            $table->dropUnique(['phone']);
            $table->dropColumn('submission_version');
        });
        // Email remains nullable because phone-only accounts may already exist.
    }
};
