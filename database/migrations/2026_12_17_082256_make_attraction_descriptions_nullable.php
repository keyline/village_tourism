<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('attractions', function (Blueprint $table) {
            $table->string('short_description', 500)->nullable()->change();
            $table->text('description')->nullable()->change();
        });
    }

    public function down(): void
    {
        DB::table('attractions')->whereNull('short_description')->update(['short_description' => '']);
        DB::table('attractions')->whereNull('description')->update(['description' => '']);

        Schema::table('attractions', function (Blueprint $table) {
            $table->string('short_description', 500)->nullable(false)->change();
            $table->text('description')->nullable(false)->change();
        });
    }
};
