<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('events', function (Blueprint $table): void {
            $table->dateTime('registration_closes_at')->nullable();
        });
        Schema::table('event_registrations', function (Blueprint $table): void {
            $table->date('event_from_date')->nullable()->change();
            $table->date('event_to_date')->nullable()->change();
            $table->string('event_schedule', 255)->nullable();
        });
    }

    public function down(): void
    {
        if (DB::table('event_registrations')->whereNull('event_from_date')->orWhereNull('event_to_date')->exists()) {
            throw new RuntimeException('Cannot roll back while month-only registrations exist. Use a forward migration to preserve them.');
        }
        Schema::table('event_registrations', function (Blueprint $table): void {
            $table->date('event_from_date')->nullable(false)->change();
            $table->date('event_to_date')->nullable(false)->change();
            $table->dropColumn('event_schedule');
        });
        Schema::table('events', function (Blueprint $table): void {
            $table->dropColumn('registration_closes_at');
        });
    }
};
