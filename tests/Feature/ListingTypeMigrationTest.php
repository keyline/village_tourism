<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Tour;
use App\Models\User;
use App\Services\ContentModules;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

class ListingTypeMigrationTest extends TestCase
{
    use RefreshDatabase;

    private function migration(): object
    {
        return require database_path('migrations/2026_12_28_065747_add_stable_listing_types_and_master_versions.php');
    }

    public function test_backfill_preserves_order_soft_deleted_links_and_renamed_labels_on_rollback(): void
    {
        $creator = User::factory()->create();
        $records = [];
        foreach (['tours', 'attractions', 'events'] as $module) {
            $class = ContentModules::MODELS[$module];
            $data = ['name' => 'Historical listing', 'description' => 'Existing listing history.', 'short_description' => 'Existing listing',
                'types' => [], 'created_by' => $creator->id, 'status' => 'approved'];
            if ($module !== 'attractions') {
                $data['category_id'] = Category::factory()->create()->id;
            }
            if ($module === 'events') {
                $data += ['time_mode' => 'dates', 'from_date' => '2027-01-01', 'to_date' => '2027-01-02'];
            }
            $records[$module] = $class::query()->forceCreate($data);
        }
        $migration = $this->migration();
        $migration->down();
        foreach ($records as $table => $record) {
            DB::table($table)->where('id', $record->id)->update(['types' => '["Zebra historical type","Alpha historical type","Zebra historical type"]', 'deleted_at' => now()]);
        }
        $migration->up();
        foreach ($records as $table => $record) {
            $fresh = $record->newQuery()->withTrashed()->findOrFail($record->id);
            $this->assertSame(['Zebra historical type', 'Alpha historical type'], $fresh->types);
            $type = $fresh->listingTypes->first();
            $type->update(['name' => 'Renamed historical type']);
            $this->assertSame(['Renamed historical type', 'Alpha historical type'], $fresh->fresh()->types);
            $this->assertSame('["Zebra historical type","Alpha historical type","Zebra historical type"]', DB::table($table)->where('id', $record->id)->value('types'));
        }
        $migration->down();
        foreach ($records as $table => $record) {
            $this->assertSame(['Renamed historical type', 'Alpha historical type'], json_decode(DB::table($table)->where('id', $record->id)->value('types'), true));
        }
        $this->assertFalse(Schema::hasTable('tour_tour_type'));
        $this->assertFalse(Schema::hasColumn('communities', 'version'));
    }

    /** @return array<string, array{string}> */
    public static function invalidTypes(): array
    {
        return ['object' => ['{}'], 'number' => ['[123]'], 'empty name' => ['[""]'], 'overlong name' => [json_encode([str_repeat('a', 101)])]];
    }

    #[DataProvider('invalidTypes')]
    public function test_invalid_legacy_values_stop_before_schema_changes(string $types): void
    {
        $record = Tour::query()->forceCreate(['name' => 'Historical listing', 'short_description' => 'Existing', 'description' => 'Existing history.',
            'category_id' => Category::factory()->create()->id, 'types' => [], 'created_by' => User::factory()->create()->id]);
        $migration = $this->migration();
        $migration->down();
        DB::table('tours')->where('id', $record->id)->update(['types' => $types]);
        try {
            $migration->up();
            $this->fail('Invalid legacy values were accepted.');
        } catch (RuntimeException $exception) {
            $this->assertStringContainsString('Invalid type', $exception->getMessage());
        }
        $this->assertFalse(Schema::hasTable('tour_tour_type'));
        $this->assertFalse(Schema::hasColumn('communities', 'version'));
        $this->assertSame($types, DB::table('tours')->where('id', $record->id)->value('types'));
    }
}
