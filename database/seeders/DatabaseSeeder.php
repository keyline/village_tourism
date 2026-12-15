<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $this->call(CategorySeeder::class);
        $this->call(TransportMasterSeeder::class);
        $this->call(HeadquarterSeeder::class);
        $this->call(DistrictSeeder::class);
        $this->call(TalukaSeeder::class);
        $this->call(VillageMasterSeeder::class);
        $this->call(AccommodationTypeSeeder::class);
        $this->call(OfferingTypeSeeder::class);
        $this->call(TourTypeSeeder::class);
        $this->call(AttractionTypeSeeder::class);
        $this->call(EventTypeSeeder::class);
        $this->call(CommunitySeeder::class);
        $this->call(AppBannerSeeder::class);
        $this->call(AppContactSettingSeeder::class);
        $this->call(AppUpdateSettingSeeder::class);

        if (config('admin.initial_password')) {
            $this->call(SuperAdminSeeder::class);
        }
    }
}
