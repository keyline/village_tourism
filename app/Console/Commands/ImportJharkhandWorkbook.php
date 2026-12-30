<?php

namespace App\Console\Commands;

use App\Services\ContentModules;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

#[Signature('app:import-jharkhand-workbook')]
#[Description('Import Jharkhand workbook records and illustrative listing images')]
class ImportJharkhandWorkbook extends Command
{
    private int $stateId;

    private int $adminId;

    private array $districts = [];

    private array $villages = [];

    private array $categories = [];

    private array $counts = [];

    public function handle(): int
    {
        $sheets = json_decode(file_get_contents(database_path('seeders/jharkhand_2026.json')), true, 512, JSON_THROW_ON_ERROR);
        $this->stateId = (int) DB::table('states')->where('name', 'Jharkhand')->value('id');
        $this->adminId = (int) DB::table('users')->where('role', 'super_admin')->value('id');
        if (! $this->stateId || ! $this->adminId) {
            throw new RuntimeException('Jharkhand state and a Super Admin account are required.');
        }
        $this->categories = DB::table('categories')->pluck('id', 'name')->all();
        DB::transaction(function () use ($sheets): void {
            $this->districts($sheets['Airports &Railway']);
            $this->villages($sheets['Zone_Subzone']);
            $this->tours($sheets['Tour']);
            $this->attractions($sheets['Attractions']);
            $this->events($sheets['Events']);
            $this->accommodations($sheets['Accomodation']);
            $this->offerings($sheets['Offerings']);
            $this->businesses($sheets['Local Business']);
            $this->agencies($sheets['Guide Tour Agency']);
            $this->cleanLegacyTransport($sheets);
        }, 3);
        $this->cleanOrphanPhotos();
        foreach ($this->counts as $table => $count) {
            $this->line($table.': '.$count);
        }

        return self::SUCCESS;
    }

    private function districts(array $rows): void
    {
        foreach ($rows as $row) {
            $name = trim($row['A']);
            $districtId = $this->record('districts', ['state_id' => $this->stateId, 'name' => $name], ['by_road' => $row['D'] ?? null, 'short_description' => $row['F'] ?? null, 'description' => $row['G'] ?? null]);
            $this->districts[$name] = $districtId;
            foreach ($this->canonicalTransport($row['B'] ?? '', 'airport') as $airport) {
                $this->link('airport_district', ['airport_id' => $this->record('airports', ['name' => $airport]), 'district_id' => $districtId]);
            }
            foreach ($this->canonicalTransport($row['C'] ?? '', 'rail') as $station) {
                $this->link('district_rail_station', ['rail_station_id' => $this->record('rail_stations', ['name' => $station]), 'district_id' => $districtId]);
            }
            if (! empty($row['E'])) {
                $this->link('district_headquarter', ['headquarter_id' => $this->record('headquarters', ['state_id' => $this->stateId, 'name' => trim($row['E'])]), 'district_id' => $districtId]);
            }
            foreach (preg_split('/[,;\s]+/', $row['H'] ?? '') ?: [] as $pin) {
                if (preg_match('/^\d{6}$/', $pin)) {
                    $this->record('district_pins', ['district_id' => $districtId, 'pin' => $pin]);
                }
            }
        }
    }

    private function villages(array $rows): void
    {
        foreach ($rows as $row) {
            $district = trim($row['A']);
            $districtId = $this->districts[$district];
            $talukaId = empty($row['B']) ? null : $this->record('talukas', ['district_id' => $districtId, 'name' => trim($row['B'])], ['state_id' => $this->stateId]);
            $hqId = empty($row['G']) ? null : $this->record('headquarters', ['state_id' => $this->stateId, 'name' => trim($row['G'])]);
            $community = trim($row['H'] ?? '');
            $id = $this->record('villages', ['name' => trim($row['C']), 'district' => $district, 'state' => 'Jharkhand'], [
                'state_id' => $this->stateId, 'district_id' => $districtId, 'taluka_id' => $talukaId,
                'location_type' => $row['D'] ?? 'Village', 'headquarter_id' => $hqId,
                'hq_distance_km' => is_numeric($row['I'] ?? null) ? $row['I'] : null,
                'latitude' => is_numeric($row['J'] ?? null) ? $row['J'] : null,
                'longitude' => is_numeric($row['K'] ?? null) ? $row['K'] : null,
                'community' => $community ?: null,
                'community_id' => $community ? $this->record('communities', ['name' => $community]) : null,
                'short_description' => $row['L'] ?? null, 'description' => $row['M'] ?? null,
            ]);
            $this->villages[$district.'|'.trim($row['C'])] = $id;
            foreach ($this->canonicalTransport($row['E'] ?? '', 'airport') as $airport) {
                $this->link('airport_village', ['airport_id' => $this->record('airports', ['name' => $airport]), 'village_id' => $id]);
            }
            foreach ($this->canonicalTransport($row['F'] ?? '', 'rail') as $station) {
                $this->link('rail_station_village', ['rail_station_id' => $this->record('rail_stations', ['name' => $station]), 'village_id' => $id]);
            }
        }
    }

    private function tours(array $rows): void
    {
        foreach ($rows as $row) {
            $tourDistricts = array_map('trim', explode(';', $row['E']));
            $district = $tourDistricts[0];
            $types = array_map('trim', explode(',', $row['H'] ?? 'Cultural'));
            foreach ($types as $type) {
                $this->record('tour_types', ['name' => $type]);
            }
            $id = $this->listing('tours', trim($row['A']), $district, $this->location($district, $row['D'] ?? ''), [
                'category_id' => $this->categories['Service'], 'short_description' => $row['B'] ?? null,
                'description' => $this->detail($row['C'] ?? '', 'Route', $row['D'] ?? ''),
                'source_location' => $row['D'] ?? null, 'types' => json_encode($types, JSON_THROW_ON_ERROR),
            ]);
            foreach (array_slice($tourDistricts, 1) as $additionalDistrict) {
                $this->link('tour_village', ['tour_id' => $id, 'village_id' => $this->location($additionalDistrict, $row['D'] ?? '')]);
            }
            if (! empty($row['F'])) {
                $this->link('community_tour', ['tour_id' => $id, 'community_id' => $this->record('communities', ['name' => trim($row['F'])])]);
            }
        }
    }

    private function attractions(array $rows): void
    {
        foreach ($rows as $row) {
            $district = trim($row['A']);
            $types = [];
            foreach (['Museum', 'Historical Heritage', 'Cultural Heritage', 'Natural Heritage'] as $type) {
                if (stripos($row['F'] ?? '', strtok($type, ' ')) !== false) {
                    $types[] = $type;
                    $this->record('attraction_types', ['name' => $type]);
                }
            }
            $this->listing('attractions', trim($row['C']), $district, $this->location($district, $row['B'] ?? ''), [
                'short_description' => $row['D'] ?? null,
                'description' => $this->detail($row['E'] ?? '', 'Location', $row['B'] ?? ''),
                'types' => json_encode($types ?: ['Cultural Heritage'], JSON_THROW_ON_ERROR),
                'photo_collected_status' => 0,
            ]);
        }
    }

    private function events(array $rows): void
    {
        foreach ($rows as $row) {
            $district = trim($row['F']);
            $type = trim($row['B'] ?? 'Festival');
            $this->record('event_types', ['name' => $type]);
            $description = $this->detail($row['C'] ?? '', 'Indicative timing', $row['D'] ?? '');
            $this->listing('events', trim($row['A']), $district, $this->location($district, $row['E'] ?? ''), [
                'category_id' => $this->categories['Event'],
                'description' => $this->detail($description, 'Location', $row['E'] ?? ''),
                'types' => json_encode([$type], JSON_THROW_ON_ERROR),
                'contact_number' => $this->short($row['G'] ?? null, 25),
                'email' => $row['H'] ?? null, 'website' => $row['I'] ?? null,
            ]);
        }
    }

    private function accommodations(array $rows): void
    {
        foreach ($rows as $row) {
            $district = trim($row['B']);
            $name = trim($row['A']);
            $type = str_contains(strtolower($name), 'resort') ? 'Resort' : 'Hotel';
            $talukaId = empty($row['C']) ? null : $this->record('talukas', ['district_id' => $this->districts[$district], 'name' => trim($row['C'])], ['state_id' => $this->stateId]);
            $id = $this->listing('accommodations', $name, $district, $this->location($district, $name), [
                'category_id' => $this->categories['Accommodation'],
                'accommodation_type_id' => $this->record('accommodation_types', ['name' => $type]), 'taluka_id' => $talukaId,
            ]);
            if (! empty($row['D'])) {
                $this->record('accommodation_contacts', ['accommodation_id' => $id, 'number' => $this->short($row['D'], 25)]);
            }
        }
    }

    private function offerings(array $rows): void
    {
        foreach ($rows as $row) {
            $district = trim($row['E']);
            $typeId = $this->record('offering_types', ['name' => $this->short($row['F'] ?? 'Cultural experience', 100)]);
            $id = $this->listing('offerings', trim($row['B']), $district, $this->location($district, $row['A'] ?? ''), [
                'category_id' => $this->categories['Service'],
                'description' => $this->detail($row['C'] ?? '', 'Village or area', $row['A'] ?? ''),
                'location_text' => $row['D'] ?? null, 'link' => $row['G'] ?? null,
            ]);
            $this->link('offering_offering_type', ['offering_id' => $id, 'offering_type_id' => $typeId]);
        }
    }

    private function businesses(array $rows): void
    {
        foreach ($rows as $row) {
            $district = $this->districtFrom($row['E'] ?? '');
            $id = $this->listing('local_businesses', $this->short(trim($row['A']), 150), $district, $this->location($district, $row['E'] ?? ''), [
                'category_id' => $this->categories['Product'],
                'contact_person' => $row['C'] ?? null, 'contact_number' => $this->short($row['D'] ?? null, 30),
                'website' => $row['F'] ?? null,
                'description' => $this->detail($row['H'] ?? '', 'Location', $row['E'] ?? ''),
            ]);
            $this->link('local_business_product_category', ['local_business_id' => $id, 'product_category_id' => $this->record('product_categories', ['name' => $this->short($row['B'], 100)])]);
            $this->link('local_business_offering_type', ['local_business_id' => $id, 'offering_type_id' => $this->record('offering_types', ['name' => $this->short($row['G'] ?? 'Cultural offerings', 100)])]);
        }
    }

    private function agencies(array $rows): void
    {
        $categoryId = $this->record('product_categories', ['name' => 'Travel services']);
        $typeId = $this->record('offering_types', ['name' => 'Guided tours and visitor information']);
        foreach ($rows as $row) {
            $district = $this->districtFrom($row['D'] ?? '');
            $name = trim(($row['A'] ?? '').' '.($row['B'] ?? ''));
            $id = $this->listing('local_businesses', $this->short($name, 150), $district, $this->location($district, $row['D'] ?? ''), [
                'category_id' => $this->categories['Service'],
                'contact_number' => $this->short($row['C'] ?? null, 30),
                'description' => 'Workbook category: '.($row['E'] ?? 'Tour agency').'. Location: '.($row['D'] ?? ''),
            ]);
            $this->link('local_business_product_category', ['local_business_id' => $id, 'product_category_id' => $categoryId]);
            $this->link('local_business_offering_type', ['local_business_id' => $id, 'offering_type_id' => $typeId]);
        }
    }

    private function listing(string $table, string $name, string $district, int $villageId, array $attributes): int
    {
        $singular = $table === 'local_businesses' ? 'local_business' : rtrim($table, 's');
        $pivot = $singular.'_village';
        $foreign = $singular.'_id';
        $existing = DB::table($table)->join($pivot, $table.'.id', '=', $pivot.'.'.$foreign)
            ->join('villages', $pivot.'.village_id', '=', 'villages.id')
            ->where($table.'.name', $name)->where('villages.state_id', $this->stateId)
            ->where('villages.district_id', $this->districts[$district])->value($table.'.id');
        $id = $existing ? (int) $existing : (int) DB::table($table)->insertGetId($attributes + [
            'name' => $name, 'status' => 'approved', 'version' => 1,
            'created_by' => $this->adminId, 'reviewed_by' => $this->adminId,
            'reviewed_at' => now(), 'created_at' => now(), 'updated_at' => now(),
        ]);
        if (! $existing) {
            $this->counts[$table] = ($this->counts[$table] ?? 0) + 1;
        }
        if (in_array($table, ['tours', 'attractions', 'events'], true)) {
            $class = ContentModules::MODELS[$table];
            $class::query()->without('listingTypes')->findOrFail($id)->synchronizeListingTypes();
        }
        $this->link($pivot, [$foreign => $id, 'village_id' => $villageId]);
        $this->photo($table, $id);

        return $id;
    }

    private function photo(string $table, int $id): void
    {
        $singular = $table === 'local_businesses' ? 'local-business' : rtrim($table, 's');
        $photoTable = $table === 'local_businesses' ? 'local_business_photos' : $singular.'_photos';
        $foreign = $table === 'local_businesses' ? 'local_business_id' : $singular.'_id';
        if (DB::table($photoTable)->where($foreign, $id)->exists()) {
            return;
        }
        $source = public_path('images/jharkhand/'.$singular.'.jpg');
        $image = imagecreatefromjpeg($source);
        $thumbnail = imagescale($image, 360, 360);
        imagedestroy($image);
        ob_start();
        imagejpeg($thumbnail, null, 80);
        $thumbnailBytes = ob_get_clean();
        imagedestroy($thumbnail);
        $path = 'jharkhand-import/'.$singular.'/'.$id.'.jpg';
        $thumbPath = 'jharkhand-import/'.$singular.'/'.$id.'-thumbnail.jpg';
        $disk = Storage::disk('local');
        if (! $disk->put($path, file_get_contents($source)) || ! $disk->put($thumbPath, $thumbnailBytes)) {
            throw new RuntimeException('Could not store image for '.$table.' #'.$id);
        }
        DB::table($photoTable)->insert([$foreign => $id, 'path' => $path, 'thumbnail_path' => $thumbPath,
            'mime_type' => 'image/jpeg', 'description' => 'Illustrative image; not a photograph of this listing.',
            'created_at' => now(), 'updated_at' => now()]);
        $this->counts['photos'] = ($this->counts['photos'] ?? 0) + 1;
    }

    private function cleanOrphanPhotos(): void
    {
        $used = [];
        foreach (['tour', 'attraction', 'event', 'accommodation', 'offering', 'local_business'] as $name) {
            foreach (DB::table($name.'_photos')->where('path', 'like', 'jharkhand-import/%')->get(['path', 'thumbnail_path']) as $photo) {
                $used[$photo->path] = true;
                $used[$photo->thumbnail_path] = true;
            }
        }
        $disk = Storage::disk('local');
        foreach ($disk->allFiles('jharkhand-import') as $path) {
            if (! isset($used[$path])) {
                $disk->delete($path);
            }
        }
    }

    private function location(string $district, string $text): int
    {
        foreach ($this->villages as $key => $id) {
            [$area, $name] = explode('|', $key, 2);
            if ($area === $district && preg_match('/\b'.preg_quote($name, '/').'\b/iu', $text)) {
                return $id;
            }
        }
        $key = $district.'|'.$district;
        if (! isset($this->villages[$key])) {
            $this->villages[$key] = $this->record('villages', ['name' => $district, 'district' => $district, 'state' => 'Jharkhand'],
                ['state_id' => $this->stateId, 'district_id' => $this->districts[$district], 'location_type' => 'Town']);
        }

        return $this->villages[$key];
    }

    private function districtFrom(string $text): string
    {
        foreach (array_keys($this->districts) as $district) {
            if (stripos($text, $district) !== false) {
                return $district;
            }
        }
        if (stripos($text, 'Jamshedpur') !== false || stripos($text, 'Amadubi') !== false) {
            return 'East Singhbhum';
        }
        throw new RuntimeException('Unknown district in '.$text);
    }

    private function record(string $table, array $identity, array $attributes = []): int
    {
        $query = DB::table($table);
        foreach ($identity as $column => $value) {
            $query->where($column, $value);
        }
        $id = $query->value('id');
        if ($id) {
            return (int) $id;
        }
        $timestamps = in_array($table, ['districts', 'villages', 'talukas', 'headquarters', 'airports', 'rail_stations'], true)
            ? ['created_at' => now(), 'updated_at' => now()] : [];
        $id = (int) DB::table($table)->insertGetId($identity + $attributes + $timestamps);
        $this->counts[$table] = ($this->counts[$table] ?? 0) + 1;

        return $id;
    }

    private function link(string $table, array $identity): void
    {
        if (! DB::table($table)->where($identity)->exists()) {
            DB::table($table)->insert($identity);
        }
    }

    private function transport(string $value): array
    {
        $parts = preg_split('/[;\/]|\bor\b|\bfollowed by\b/iu', $value) ?: [];

        return array_values(array_filter(array_map(fn (string $part): string => trim($part), $parts),
            fn (string $part): bool => $part !== '' && ! str_contains(strtolower($part), 'road transfer')));
    }

    private function detail(string $description, string $label, string $value): string
    {
        return trim($description).($value !== '' ? "\n\n".$label.': '.$value : '');
    }

    private function canonicalTransport(string $value, string $mode): array
    {
        $names = $mode === 'airport'
            ? ['Birsa Munda Airport, Ranchi', 'Sonari Airport, Jamshedpur', 'Deoghar Airport', 'Gaya Airport', 'Kazi Nazrul Islam Airport, Durgapur']
            : ['Hazaribagh Town', 'Ramgarh Cantt', 'Daltonganj', 'Tatanagar', 'Sini Junction', 'Chaibasa', 'Dumka', 'Jasidih Junction', 'Deoghar', 'Baidyanath Dham', 'Giridih', 'Madhupur', 'Parasnath', 'Sahibganj', 'Lohardaga', 'Tori', 'Latehar', 'Gaya', 'Koderma', 'Bokaro Steel City', 'Dhanbad', 'Barwadih Junction', 'Ranchi', 'Hatia'];
        $matches = [];
        foreach ($names as $name) {
            $needle = $mode === 'airport' ? explode(' Airport', $name)[0] : $name;
            if (stripos($value, $needle) !== false) {
                $matches[] = $name;
            }
        }

        return $matches;
    }

    private function cleanLegacyTransport(array $sheets): void
    {
        $districtIds = array_values($this->districts);
        $villageIds = array_values($this->villages);
        foreach (['airport' => [['Airports &Railway', 'B'], ['Zone_Subzone', 'E']], 'rail' => [['Airports &Railway', 'C'], ['Zone_Subzone', 'F']]] as $mode => $columns) {
            foreach ($columns as [$sheet, $column]) {
                foreach ($sheets[$sheet] as $row) {
                    $legacy = array_diff($this->transport($row[$column] ?? ''), $this->canonicalTransport($row[$column] ?? '', $mode));
                    foreach ($legacy as $name) {
                        $table = $mode === 'airport' ? 'airports' : 'rail_stations';
                        $id = DB::table($table)->where('name', $name)->value('id');
                        if (! $id) {
                            continue;
                        }
                        $districtPivot = $mode === 'airport' ? 'airport_district' : 'district_rail_station';
                        $villagePivot = $mode === 'airport' ? 'airport_village' : 'rail_station_village';
                        $foreign = $mode === 'airport' ? 'airport_id' : 'rail_station_id';
                        DB::table($districtPivot)->where($foreign, $id)->whereIn('district_id', $districtIds)->delete();
                        DB::table($villagePivot)->where($foreign, $id)->whereIn('village_id', $villageIds)->delete();
                        if (! DB::table($districtPivot)->where($foreign, $id)->exists() && ! DB::table($villagePivot)->where($foreign, $id)->exists()) {
                            DB::table($table)->where('id', $id)->delete();
                        }
                    }
                }
            }
        }
    }

    private function short(?string $value, int $limit): ?string
    {
        return $value === null ? null : mb_substr(trim($value), 0, $limit);
    }
}
