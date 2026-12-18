<?php

namespace Tests\Feature;

use App\Models\District;
use App\Models\State;
use App\Models\Taluka;
use App\Models\User;
use App\Models\Village;
use App\Services\AdminToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class AdminStateFilterTest extends TestCase
{
    use RefreshDatabase;

    public function test_state_filter_applies_to_master_and_all_listing_indexes_with_other_filters(): void
    {
        config()->set('admin.jwt_key', bin2hex(random_bytes(32)));
        $admin = User::factory()->create(['role' => 'super_admin', 'is_active' => true]);
        $this->withCookie('admin_token', app(AdminToken::class)->issue($admin));

        $odisha = State::query()->where('name', 'Odisha')->firstOrFail();
        $jharkhand = State::query()->where('name', 'Jharkhand')->firstOrFail();
        $odishaDistrict = District::query()->create(['state_id' => $odisha->id, 'name' => 'Shared District']);
        $jharkhandDistrict = District::query()->create(['state_id' => $jharkhand->id, 'name' => 'Shared District']);
        $odishaTaluka = Taluka::query()->create(['state_id' => $odisha->id, 'district_id' => $odishaDistrict->id, 'name' => 'Shared Taluka']);
        $jharkhandTaluka = Taluka::query()->create(['state_id' => $jharkhand->id, 'district_id' => $jharkhandDistrict->id, 'name' => 'Shared Taluka']);
        $odishaVillage = Village::factory()->create(['name' => 'Shared Village', 'state' => 'Odisha', 'district' => 'Shared District', 'state_id' => $odisha->id, 'district_id' => $odishaDistrict->id]);
        $jharkhandVillage = Village::factory()->create(['name' => 'Shared Village', 'state' => 'Jharkhand', 'district' => 'Shared District', 'state_id' => $jharkhand->id, 'district_id' => $jharkhandDistrict->id]);

        foreach ([
            ['districts', 'districts', $odishaDistrict->id, $jharkhandDistrict->id],
            ['talukas', 'talukas', $odishaTaluka->id, $jharkhandTaluka->id],
            ['villages', 'villages', $odishaVillage->id, $jharkhandVillage->id],
        ] as [$route, $viewKey, $odishaId, $jharkhandId]) {
            $this->get(route('admin.'.$route.'.index', ['search' => 'Shared', 'state_id' => $jharkhand->id]))
                ->assertOk()
                ->assertViewHas($viewKey, fn ($page): bool => $page->pluck('id')->all() === [$jharkhandId])
                ->assertSee('name="state_id"', false)
                ->assertSee('value="'.$jharkhand->id.'" selected', false);
        }

        $serviceCategory = DB::table('categories')->insertGetId(['name' => 'Service', 'status' => 'active']);
        $eventCategory = DB::table('categories')->insertGetId(['name' => 'Event', 'status' => 'active']);
        $accommodationCategory = DB::table('categories')->insertGetId(['name' => 'Accommodation', 'status' => 'active']);
        $productCategory = DB::table('categories')->insertGetId(['name' => 'Product', 'status' => 'active']);
        $accommodationType = DB::table('accommodation_types')->insertGetId(['name' => 'Hotel', 'status' => 'active']);
        foreach ([
            ['tours', 'tours', 'tour_village', 'tour_id', ['category_id' => $serviceCategory, 'types' => '["Cultural"]']],
            ['attractions', 'attractions', 'attraction_village', 'attraction_id', ['types' => '["Natural Heritage"]']],
            ['events', 'events', 'event_village', 'event_id', ['category_id' => $eventCategory, 'types' => '["Festival"]']],
            ['accommodations', 'accommodations', 'accommodation_village', 'accommodation_id', ['category_id' => $accommodationCategory, 'accommodation_type_id' => $accommodationType]],
            ['offerings', 'offerings', 'offering_village', 'offering_id', ['category_id' => $serviceCategory]],
            ['local-businesses', 'localBusinesses', 'local_business_village', 'local_business_id', ['category_id' => $productCategory]],
        ] as [$route, $viewKey, $pivot, $foreign, $attributes]) {
            $table = str_replace('-', '_', $route);
            $odishaId = DB::table($table)->insertGetId(['name' => 'Shared listing', 'status' => 'approved', 'created_by' => $admin->id] + $attributes);
            $jharkhandId = DB::table($table)->insertGetId(['name' => 'Shared listing', 'status' => 'approved', 'created_by' => $admin->id] + $attributes);
            DB::table($pivot)->insert([[$foreign => $odishaId, 'village_id' => $odishaVillage->id], [$foreign => $jharkhandId, 'village_id' => $jharkhandVillage->id]]);

            $this->get(route('admin.'.$route.'.index', ['search' => 'Shared', 'status' => 'approved', 'state_id' => $jharkhand->id]))
                ->assertOk()
                ->assertViewHas($viewKey, fn ($page): bool => $page->pluck('id')->all() === [$jharkhandId])
                ->assertSee('name="state_id"', false);
        }

        $this->get(route('admin.tours.index', ['state_id' => 999999]))->assertSessionHasErrors('state_id');
    }
}
