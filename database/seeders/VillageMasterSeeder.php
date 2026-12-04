<?php

namespace Database\Seeders;

use App\Models\Airport;
use App\Models\District;
use App\Models\Headquarter;
use App\Models\RailStation;
use App\Models\Taluka;
use App\Models\Village;
use Illuminate\Database\Seeder;

class VillageMasterSeeder extends Seeder
{
    public function run(): void
    {
        foreach ($this->rows() as $row) {
            $district = District::query()->where('name', $row['district'])->whereHas('state', fn ($query) => $query->where('name', 'Odisha'))->firstOrFail();
            $taluka = Taluka::query()->where('district_id', $district->id)->where('name', $row['taluka'])->firstOrFail();
            $village = Village::query()->firstOrCreate(
                ['name' => $row['name'], 'district' => $district->name, 'state' => 'Odisha'],
                [
                    'state_id' => $district->state_id,
                    'district_id' => $district->id,
                    'taluka_id' => $taluka->id,
                    'location_type' => $row['type'],
                    'headquarter_id' => Headquarter::query()->where('name', $row['hq'])->value('id'),
                    'hq_distance_km' => $row['distance'],
                    'latitude' => $row['latitude'],
                    'longitude' => $row['longitude'],
                    'community' => $row['community'],
                    'short_description' => $row['short'],
                    'description' => $row['description'],
                ],
            );

            if ($village->wasRecentlyCreated) {
                $village->airports()->sync(Airport::query()->whereIn('name', $row['airports'])->pluck('id'));
                $village->railStations()->sync(RailStation::query()->whereIn('name', $row['stations'])->pluck('id'));
            }
        }
    }

    /** @return array<int, array<string, mixed>> */
    private function rows(): array
    {
        return [
            ['district' => 'Koraput', 'taluka' => 'Kotpad', 'name' => 'Kotpad', 'type' => 'Town', 'airports' => ['Jeypore Airport'], 'stations' => ['Kotpad Road Railway Station', 'Jeypore Railway Station'], 'hq' => 'Koraput', 'distance' => 65, 'latitude' => 19.161232, 'longitude' => 82.343855, 'community' => 'Mirgan, Bhatra', 'short' => 'Kotpad handloom, terracotta, woodcraft, pottery, folk song and dance', 'description' => 'Kotpad is renowned for its GI-tagged handloom woven by the Mirgan community, using natural dyes and distinctive tribal motifs. The area also has terracotta, pottery and woodcraft traditions, with Bhatra folk music and dance forming part of its cultural landscape.'],
            ['district' => 'Koraput', 'taluka' => 'Kundra', 'name' => 'Keramati Kenduguda', 'type' => 'Village', 'airports' => ['Jeypore Airport'], 'stations' => ['Jeypore Railway Station'], 'hq' => 'Koraput', 'distance' => 50, 'latitude' => 18.9306, 'longitude' => 82.3885, 'community' => 'Durua', 'short' => 'Basketry, folk song and dance', 'description' => 'Keramati Kenduguda is identified as a cultural location for basketry and folk song and dance of the Durua tribe. Village visits can introduce visitors to lifestyle, cultural practices, folklore of the Durua tribe.'],
            ['district' => 'Koraput', 'taluka' => 'Lamtaput', 'name' => 'Guneipada Bairipada', 'type' => 'Village', 'airports' => ['Jeypore Airport'], 'stations' => ['Koraput Junction', 'Jeypore Railway Station'], 'hq' => 'Koraput', 'distance' => 40, 'latitude' => 18.864524, 'longitude' => 82.877522, 'community' => 'Gadaba', 'short' => 'Folk song and dance, Kerang weaving', 'description' => 'Guneipada Bairipada and surrounding villages offers a combination of Gadaba folk song and dance, and Kerang weaving. Visitors can explore nature site like Duduma waterfall, and visit Onkadelli weekly haat held every Thursday where one can meet the Bonda tribes known for their distinctive attire.'],
            ['district' => 'Koraput', 'taluka' => 'Laxmipur', 'name' => 'Khejuriput', 'type' => 'Village', 'airports' => ['Jeypore Airport'], 'stations' => [], 'hq' => 'Koraput', 'distance' => 80, 'latitude' => 18.98222, 'longitude' => 83.11243, 'community' => 'Kandha', 'short' => 'Talamiting Waterfall, terracotta, basketry, folk instruments, pottery', 'description' => 'Laxmipur combines natural attractions such as Talamiting Waterfall with terracotta, basketry, pottery and folk performance traditions of Kandha community. The village of Khejuriput also has a Shiva cave'],
            ['district' => 'Koraput', 'taluka' => 'Dasmantpur', 'name' => 'Dasmantpur', 'type' => 'Village', 'airports' => ['Jeypore Airport'], 'stations' => ['Koraput Junction', 'Jeypore Railway Station'], 'hq' => 'Koraput', 'distance' => 44, 'latitude' => 19.04568, 'longitude' => 82.921246, 'community' => 'Paraja', 'short' => 'Punjisil Waterfall, terracotta, folk song and dance, pottery', 'description' => 'Dasmantpur is associated with Punjisil Waterfall and local traditions of terracotta, folk song and dance of Paraja community. The location supports nature-and-culture itineraries with community participation.'],
            ['district' => 'Koraput', 'taluka' => 'Baipariguda', 'name' => 'Baipariguda', 'type' => 'Village', 'airports' => ['Jeypore Airport'], 'stations' => ['Jeypore Railway Station'], 'hq' => 'Koraput', 'distance' => 21, 'latitude' => 18.751105, 'longitude' => 82.433295, 'community' => 'Paraja', 'short' => 'Gupteswar Cave Temple, pottery, basketry, folk song and dance', 'description' => 'Baipariguda provides access to the Gupteswar cave and forest landscape. Pottery, basketry and Paraja folk song and dance are among the cultural practices associated with the area.'],
            ['district' => 'Mayurbhanj', 'taluka' => 'Baripada', 'name' => 'Baripada', 'type' => 'Town', 'airports' => ['Biju Patnaik International Airport'], 'stations' => ['Baripada Railway Station'], 'hq' => 'Baripada', 'distance' => 1, 'latitude' => 21.932234, 'longitude' => 86.751694, 'community' => 'Mayurbhanj Chhau practitioners; local artisan and cultural groups', 'short' => 'Mayurbhanj Chhau, Baripada Rath Yatra, royal heritage, temples, local cuisine', 'description' => 'Baripada is the district headquarters and a major cultural centre. It is associated with Mayurbhanj Chhau, the Bhanja royal heritage, Belgadia Palace, historic temples and the distinctive Rath Yatra during which women pull the chariot of Goddess Subhadra.'],
            ['district' => 'Mayurbhanj', 'taluka' => 'Baripada', 'name' => 'Rangamatia', 'type' => 'Village', 'airports' => ['Biju Patnaik International Airport'], 'stations' => ['Baripada Railway Station'], 'hq' => 'Baripada', 'distance' => 12, 'latitude' => 21.8941, 'longitude' => 86.7741, 'community' => 'Sabai grass artisan women; Rangamatia producer group', 'short' => 'Sabai grass weaving, women-led producer group, craft demonstrations', 'description' => 'Rangamatia is one of the Sabai grass craft locations in Mayurbhanj. The women-led producer group has been identified as having approximately 45 members. Visitors can learn about grass preparation, weaving techniques, contemporary product development and participate in workshops through artisan-led sessions. One can also visit nature sites around Baripada like Simlipal forests and waterfall.'],
            ['district' => 'Mayurbhanj', 'taluka' => 'Baripada', 'name' => 'Goaldihi', 'type' => 'Village', 'airports' => ['Biju Patnaik International Airport'], 'stations' => ['Baripada Railway Station'], 'hq' => 'Baripada', 'distance' => 15, 'latitude' => 21.896, 'longitude' => 86.7319, 'community' => 'Sabai grass artisans; local craft households', 'short' => 'Sabai grass weaving, baskets, mats and lifestyle products', 'description' => 'Gohaldihi is identified by the Odisha handicrafts cluster listing as a Sabai grass weaving centre. The local producer group is reported as having approximately 35 members. Visitors can learn about grass preparation, weaving techniques, contemporary product development and participate in workshops through artisan-led sessions. One can also visit nature sites around Baripada like Simlipal forests and waterfall.'],
            ['district' => 'Mayurbhanj', 'taluka' => 'Suliapada', 'name' => 'Badsole', 'type' => 'Village', 'airports' => ['Biju Patnaik International Airport'], 'stations' => ['Baripada Railway Station'], 'hq' => 'Baripada', 'distance' => 20, 'latitude' => 22.1639, 'longitude' => 86.6784, 'community' => 'Sabai grass artisan households', 'short' => 'Sabai grass craft and weaving', 'description' => 'Badsole is among the Sabai grass craft villages identified in the Mayurbhanj project landscape. Visitors can learn about grass preparation, weaving techniques, contemporary product development and participate in workshops through artisan-led sessions. One can also visit nature sites around Baripada like Simlipal forests and waterfall.'],
            ['district' => 'Mayurbhanj', 'taluka' => 'Suliapada', 'name' => 'Salasahi', 'type' => 'Village', 'airports' => ['Biju Patnaik International Airport'], 'stations' => ['Baripada Railway Station'], 'hq' => 'Baripada', 'distance' => 25, 'latitude' => 21.9973056, 'longitude' => 86.88575, 'community' => 'Maa Andharibudhi Sabai Producer Group', 'short' => 'Sabai grass weaving, women-led producer group', 'description' => 'Salasahi is associated with the Maa Andharibudhi Sabai Producer Group, reported to have approximately 40 members. Visitors can learn about grass preparation, weaving techniques, contemporary product development and participate in workshops through artisan-led sessions. One can also visit nature sites around Baripada like Simlipal forests and waterfall.'],
            ['district' => 'Mayurbhanj', 'taluka' => 'Kusumi', 'name' => 'Kuriakhunta', 'type' => 'Village', 'airports' => ['Biju Patnaik International Airport'], 'stations' => ['Baripada Railway Station'], 'hq' => 'Baripada', 'distance' => 25, 'latitude' => 21.6989, 'longitude' => 86.6745, 'community' => 'Dokra metal casters', 'short' => 'Dokra metal casting, lost-wax technique, artisan workshops', 'description' => 'Kuriakhunta is known as a Dokra craft location, with more than 100 artisans reported in the local cluster. The lost-wax metal casting process creates ritual, figurative and decorative objects. Visitors can interact with artists, learn the process and participate in workshops. One can also visit nature sites around Baripada like Simlipal forests and waterfall.'],
        ];
    }
}
