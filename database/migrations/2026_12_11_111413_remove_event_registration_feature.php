<?php

use App\Notifications\ActivityNotification;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::dropIfExists('event_registration_hosts');
        Schema::dropIfExists('event_registrations');

        if (Schema::hasColumn('events', 'registration_closes_at')) {
            Schema::table('events', function (Blueprint $table): void {
                $table->dropColumn('registration_closes_at');
            });
        }

        DB::table('notifications')->where('type', ActivityNotification::class)
            ->whereIn('data->kind', ['registration-confirmed', 'registration-received'])->delete();
    }

    public function down(): void
    {
        throw new RuntimeException('Event registration was permanently removed. Restore a database backup or use a forward migration; deleted records cannot be recovered by rollback.');
    }
};
