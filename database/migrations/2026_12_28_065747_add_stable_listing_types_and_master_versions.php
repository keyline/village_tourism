<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const MASTERS = ['villages', 'states', 'districts', 'talukas', 'airports', 'rail_stations', 'headquarters', 'communities', 'accommodation_types', 'offering_types', 'product_categories', 'tour_types', 'attraction_types', 'event_types'];

    private const LISTINGS = [
        ['tours', 'tour', 'tour_types', 'tour_type'],
        ['attractions', 'attraction', 'attraction_types', 'attraction_type'],
        ['events', 'event', 'event_types', 'event_type'],
    ];

    public function up(): void
    {
        foreach (self::LISTINGS as [$table]) {
            DB::table($table)->orderBy('id')->chunkById(500, function ($records) use ($table): void {
                foreach ($records as $record) {
                    $names = json_decode($record->types ?? '[]', false, 512, JSON_THROW_ON_ERROR);
                    if (! is_array($names) || ! array_is_list($names)) {
                        throw new RuntimeException('Invalid type list in '.$table.' #'.$record->id.'. Correct it before migrating.');
                    }
                    foreach ($names as $name) {
                        if (! is_string($name) || trim($name) === '' || mb_strlen($name) > 100) {
                            throw new RuntimeException('Invalid type name in '.$table.' #'.$record->id.'. Correct it before migrating.');
                        }
                    }
                }
            });
        }
        foreach (self::MASTERS as $table) {
            Schema::table($table, fn (Blueprint $blueprint) => $blueprint->unsignedInteger('version')->default(1));
        }
        foreach (self::LISTINGS as [$table, $singular, $master, $type]) {
            $pivot = $singular.'_'.$type;
            Schema::create($pivot, function (Blueprint $blueprint) use ($table, $singular, $master, $type): void {
                $blueprint->foreignId($singular.'_id')->constrained($table)->cascadeOnDelete();
                $blueprint->foreignId($type.'_id')->constrained($master)->restrictOnDelete();
                $blueprint->unsignedInteger('position')->default(0);
                $blueprint->primary([$singular.'_id', $type.'_id']);
            });
            DB::table($table)->orderBy('id')->chunkById(500, function ($records) use ($singular, $master, $type, $pivot): void {
                foreach ($records as $record) {
                    foreach (array_unique(json_decode($record->types ?? '[]', false, 512, JSON_THROW_ON_ERROR)) as $position => $name) {
                        $id = DB::table($master)->where('name', $name)->value('id');
                        if ($id === null) {
                            $id = DB::table($master)->insertGetId(['name' => $name]);
                        }
                        DB::table($pivot)->insertOrIgnore([$singular.'_id' => $record->id, $type.'_id' => $id, 'position' => $position]);
                    }
                }
            });
        }
    }

    public function down(): void
    {
        foreach (self::LISTINGS as [$table, $singular, $master, $type]) {
            $pivot = $singular.'_'.$type;
            DB::table($table)->orderBy('id')->chunkById(500, function ($records) use ($table, $singular, $master, $type, $pivot): void {
                foreach ($records as $record) {
                    $names = DB::table($pivot)->join($master, $master.'.id', '=', $pivot.'.'.$type.'_id')
                        ->where($pivot.'.'.$singular.'_id', $record->id)->orderBy($pivot.'.position')->orderBy($master.'.id')->pluck($master.'.name')->all();
                    DB::table($table)->where('id', $record->id)->update(['types' => json_encode($names, JSON_THROW_ON_ERROR)]);
                }
            });
            Schema::drop($pivot);
        }
        foreach (self::MASTERS as $table) {
            Schema::table($table, fn (Blueprint $blueprint) => $blueprint->dropColumn('version'));
        }
    }
};
