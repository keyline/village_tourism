<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('headquarters', function (Blueprint $table) {
            $table->foreignId('state_id')->nullable()->after('id')->constrained('states')->restrictOnDelete();
        });

        $linkedStates = DB::table('district_headquarter as dh')
            ->join('districts as d', 'd.id', '=', 'dh.district_id')
            ->selectRaw('dh.headquarter_id, MIN(d.state_id) as state_id')
            ->groupBy('dh.headquarter_id')
            ->havingRaw('COUNT(DISTINCT d.state_id) = 1')
            ->get();

        foreach ($linkedStates as $linkedState) {
            DB::table('headquarters')->where('id', $linkedState->headquarter_id)->update(['state_id' => $linkedState->state_id]);
        }

        Schema::table('headquarters', function (Blueprint $table) {
            $table->dropUnique('headquarters_name_unique');
            $table->unique(['state_id', 'name']);
        });
    }

    public function down(): void
    {
        Schema::table('headquarters', function (Blueprint $table) {
            $table->dropUnique('headquarters_state_id_name_unique');
            $table->unique('name');
            $table->dropConstrainedForeignId('state_id');
        });
    }
};
