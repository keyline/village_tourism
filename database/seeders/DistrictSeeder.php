<?php

namespace Database\Seeders;

use App\Models\Airport;
use App\Models\District;
use App\Models\Headquarter;
use App\Models\RailStation;
use App\Models\State;
use Illuminate\Database\Seeder;

class DistrictSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $stateId = State::query()->where('name', 'Odisha')->value('id');

        foreach ([
            [
                'name' => 'Koraput',
                'by_road' => 'Connected through NH 26 and state highways; road distances vary by destination.',
                'short_description' => 'Eastern Ghats landscapes, waterfalls, tribal heritage, handloom, handicraft, folk music and dance, nature',
                'description' => 'Koraput is a highland district in southern Odisha, known for the Deomali hills, Duduma Waterfall, Kolab Reservoir and forested landscapes. Its living heritage includes Kotpad handloom, Kerang weaving, crafts, folk music and dance.',
                'airports' => ['Jeypore Airport', 'Visakhapatnam Airport', 'Jagdalpur Airport'],
                'stations' => ['Koraput Junction', 'Jeypore Railway Station'],
                'headquarters' => ['Koraput', 'Jeypore'],
                'pins' => ['764020'],
            ],
            [
                'name' => 'Mayurbhanj',
                'by_road' => 'Connected by road from Bhubaneswar, Balasore, Jharkhand and West Bengal; distances vary by destination.',
                'short_description' => 'Similipal forests, waterfalls, Chhau dance, royal heritage, handicraft, nature',
                'description' => 'Mayurbhanj in northern Odisha brings together Similipal, Bhanja dynasty heritage and the living traditions of Adivasi communities. Baripada and Rairangpur are known for Chhau and Rath Yatra.',
                'airports' => ['Biju Patnaik International Airport', 'Netaji Subhas Chandra Bose International Airport'],
                'stations' => ['Baripada Railway Station', 'Baleshwar Railway Station'],
                'headquarters' => ['Baripada'],
                'pins' => ['757001'],
            ],
        ] as $item) {
            $district = District::query()->firstOrCreate(
                ['state_id' => $stateId, 'name' => $item['name']],
                ['by_road' => $item['by_road'], 'short_description' => $item['short_description'], 'description' => $item['description']],
            );

            if (! $district->wasRecentlyCreated) {
                continue;
            }

            $district->airports()->sync(Airport::query()->whereIn('name', $item['airports'])->pluck('id'));
            $district->railStations()->sync(RailStation::query()->whereIn('name', $item['stations'])->pluck('id'));
            $district->headquarters()->sync(Headquarter::query()->whereIn('name', $item['headquarters'])->pluck('id'));
            $district->pins()->createMany(array_map(fn (string $pin): array => ['pin' => $pin], $item['pins']));
        }
    }
}
