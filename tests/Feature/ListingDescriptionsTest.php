<?php

namespace Tests\Feature;

use App\Models\Accommodation;
use App\Models\AccommodationType;
use App\Models\Category;
use App\Models\District;
use App\Models\Event;
use App\Models\LocalBusiness;
use App\Models\Offering;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Services\ListingDescription;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class ListingDescriptionsTest extends TestCase
{
    use RefreshDatabase;

    public function test_plain_descriptions_keep_their_existing_line_breaks(): void
    {
        $descriptions = app(ListingDescription::class);
        $this->assertSame("Craft & heritage\nNext line", $descriptions->plainText("Craft & heritage\nNext line"));
        $this->assertSame("Craft\nNext line", $descriptions->plainText("<p>Craft<br>\nNext line</p>"));
    }

    public function test_additive_migration_and_matching_sql_preserve_existing_listing_data(): void
    {
        $state = State::query()->where('name', 'Odisha')->firstOrFail();
        $district = District::query()->firstOrCreate(['state_id' => $state->id, 'name' => 'Koraput']);
        $taluka = Taluka::query()->create(['state_id' => $state->id, 'district_id' => $district->id, 'name' => 'Jeypore']);
        $category = Category::factory()->create();
        $user = User::factory()->create();
        $records = [];
        foreach ([
            Accommodation::class => ['accommodation_type_id' => AccommodationType::query()->create(['name' => 'Homestay'])->id, 'taluka_id' => $taluka->id],
            Event::class => ['description' => 'An existing festival.', 'types' => ['Festival'], 'time_mode' => 'months', 'from_month' => 1, 'to_month' => 2],
            Offering::class => ['description' => 'An existing craft.', 'location_text' => 'Village centre'],
            LocalBusiness::class => ['description' => '<p>An existing business.</p>', 'contact_person' => 'Artisan', 'contact_number' => '9876543210'],
        ] as $class => $attributes) {
            $record = new $class;
            $record->forceFill([...$attributes, 'name' => 'Existing listing', 'category_id' => $category->id, 'created_by' => $user->id, 'status' => 'approved', 'version' => 9])->save();
            $records[] = $record;
        }
        $migration = require database_path('migrations/2026_12_11_140536_add_descriptions_to_all_listing_types.php');
        $migration->down();
        $before = [];
        foreach ($records as $record) {
            $before[$record->getTable()] = (array) DB::table($record->getTable())->where('id', $record->id)->first();
        }
        $migration->up();
        $migration->up();
        foreach ($records as $record) {
            $after = (array) DB::table($record->getTable())->where('id', $record->id)->first();
            $this->assertNull($after['short_description']);
            if ($record instanceof Accommodation) {
                $this->assertNull($after['description']);
            }
            $this->assertSame($before[$record->getTable()], array_intersect_key($after, $before[$record->getTable()]));
        }
        $migration->down();
        $sql = file_get_contents(database_path('migrations/sql/2026_12_11_140536_add_descriptions_to_all_listing_types.sql'));
        $sql = preg_replace('/^--.*$/m', '', $sql);
        foreach (array_filter(array_map('trim', explode(';', $sql))) as $statement) {
            DB::unprepared($statement);
        }
        foreach ($records as $record) {
            $after = (array) DB::table($record->getTable())->where('id', $record->id)->first();
            $this->assertTrue(Schema::hasColumn($record->getTable(), 'short_description'));
            $this->assertSame($before[$record->getTable()], array_intersect_key($after, $before[$record->getTable()]));
        }
        $this->assertTrue(Schema::hasColumn('accommodations', 'description'));
    }
}
