<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('push_devices', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('installation_hash', 64)->unique();
            $fid = $table->string('fid', 22)->unique();
            if (in_array(Schema::getConnection()->getDriverName(), ['mysql', 'mariadb'], true)) {
                $fid->collation('utf8mb4_bin');
            }
            $table->string('platform', 10);
            $table->string('session_hash', 64)->index();
            $table->uuid('binding_id');
            $table->timestamp('last_seen_at');
            $table->timestamps();
        });
        Schema::create('push_deliveries', function (Blueprint $table): void {
            $table->id();
            $table->foreignUuid('notification_id')->constrained('notifications')->cascadeOnDelete();
            $table->foreignId('push_device_id')->constrained()->cascadeOnDelete();
            $table->uuid('binding_id');
            $table->timestamp('sent_at')->nullable();
            $table->timestamp('failed_at')->nullable();
            $table->timestamps();
            $table->unique(['notification_id', 'push_device_id']);
            $table->index(['sent_at', 'failed_at', 'created_at'], 'push_deliveries_pending_index');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('push_deliveries');
        Schema::dropIfExists('push_devices');
    }
};
