<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('tours', function (Blueprint $table) {
            $table->string('short_description', 500)->nullable()->change();
            $table->text('description')->nullable()->change();
        });
    }

    public function down(): void
    {
        DB::table('tours')->whereNull('short_description')->update(['short_description' => '']);
        DB::table('tours')->whereNull('description')->update(['description' => '']);

        Schema::table('tours', function (Blueprint $table) {
            $table->string('short_description', 500)->nullable(false)->change();
            $table->text('description')->nullable(false)->change();
        });
    }
};
