<?php

namespace App\Console\Commands;

use App\Services\ContentModules;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

#[Signature('app:import-odisha-workbook')]
#[Description('Import Odisha workbook records and illustrative listing images')]
class ImportOdishaWorkbook extends Command
{
    private int $stateId;

    private int $adminId;

    private array $districts = [];

    private array $villages = [];

    private array $categories = [];

    private array $counts = [];

    private array $obsoletePhotoPaths = [];

    public function handle(): int
    {
        $sheets = json_decode(file_get_contents(database_path('seeders/odisha_2026.json')), true, 512, JSON_THROW_ON_ERROR);
        $this->stateId = (int) DB::table('states')->where('name', 'Odisha')->value('id');
        $this->adminId = (int) DB::table('users')->where('role', 'super_admin')->value('id');
        if (! $this->stateId || ! $this->adminId) {
            throw new RuntimeException('Odisha state and a Super Admin account are required.');
        }
        $this->categories = DB::table('categories')->pluck('id', 'name')->all();
        DB::transaction(function () use ($sheets): void {
            $this->clearPreviousOdishaData($sheets['Airports &Railway']);
            $this->districts($sheets['Airports &Railway']);
            $this->villages($sheets['Zone_Subzone']);
            $this->tours($sheets['Tour']);
            $this->attractions($sheets['Attractions']);
            $this->events($sheets['Events']);
            $this->accommodations($sheets['Accomodation']);
            $this->offerings($sheets['Offerings']);
            $this->businesses($sheets['Local Business']);
            $this->agencies($sheets['Guide Tour Agency']);
        }, 3);
        $this->deleteObsoletePhotos();
        $this->cleanOrphanPhotos();
        foreach ($this->counts as $table => $count) {
            $this->line($table.': '.$count);
        }

        return self::SUCCESS;
    }

    private function clearPreviousOdishaData(array $districtRows): void
    {
        $villageIds = DB::table('villages')->where('state_id', $this->stateId)->pluck('id')->all();

        foreach (['tours', 'attractions', 'events', 'accommodations', 'offerings', 'local_businesses'] as $table) {
            $singular = $table === 'local_businesses' ? 'local_business' : rtrim($table, 's');
            $pivot = $singular.'_village';
            $foreign = $singular.'_id';
            $ids = DB::table($pivot)->whereIn('village_id', $villageIds)->distinct()->pluck($foreign)->all();
            if ($table === 'accommodations') {
                $odishaTalukaIds = DB::table('talukas')->where('state_id', $this->stateId)->pluck('id')->all();
                $ids = array_values(array_unique(array_merge($ids,
                    DB::table('accommodations')->whereIn('taluka_id', $odishaTalukaIds)->pluck('id')->all())));
            }
            if ($ids === []) {
                continue;
            }

            if (DB::table($pivot)->join('villages', 'villages.id', '=', $pivot.'.village_id')
                ->whereIn($pivot.'.'.$foreign, $ids)->where('villages.state_id', '!=', $this->stateId)->exists()) {
                throw new RuntimeException('An Odisha '.$table.' record is linked to another state.');
            }

            $photoTable = $singular.'_photos';
            foreach (DB::table($photoTable)->whereIn($foreign, $ids)->get(['path', 'thumbnail_path']) as $photo) {
                $this->obsoletePhotoPaths[] = $photo->path;
                $this->obsoletePhotoPaths[] = $photo->thumbnail_path;
            }
            DB::table($table)->whereIn('id', $ids)->delete();
            $this->counts['removed_'.$table] = count($ids);
        }

        $retainedVillageIds = DB::table('villager_profiles')->whereIn('village_id', $villageIds)->pluck('village_id')
            ->merge(DB::table('village_villager_profile')->whereIn('village_id', $villageIds)->pluck('village_id'))
            ->unique()->values()->all();
        $retainedVillageIds = array_values(array_unique(array_merge($retainedVillageIds,
            DB::table('announcement_village')->whereIn('village_id', $villageIds)->pluck('village_id')->all(),
            DB::table('listings')->whereIn('village_id', $villageIds)->pluck('village_id')->all())));

        DB::table('airport_village')->whereIn('village_id', $villageIds)->delete();
        DB::table('rail_station_village')->whereIn('village_id', $villageIds)->delete();
        DB::table('villages')->whereIn('id', $villageIds)->whereNotIn('id', $retainedVillageIds)->delete();
        DB::table('villages')->whereIn('id', $retainedVillageIds)->update(['headquarter_id' => null]);

        $districtIds = DB::table('districts')->where('state_id', $this->stateId)->pluck('id')->all();
        DB::table('airport_district')->whereIn('district_id', $districtIds)->delete();
        DB::table('district_rail_station')->whereIn('district_id', $districtIds)->delete();
        DB::table('district_headquarter')->whereIn('district_id', $districtIds)->delete();
        DB::table('district_pins')->whereIn('district_id', $districtIds)->delete();
        DB::table('talukas')->whereIn('district_id', $districtIds)
            ->whereNotIn('id', DB::table('villages')->where('state_id', $this->stateId)->whereNotNull('taluka_id')->pluck('taluka_id')->all())
            ->delete();
        DB::table('headquarters')->where('state_id', $this->stateId)->delete();

        $newDistricts = array_map(fn (array $row): string => trim($row['A']), $districtRows);
        DB::table('districts')->where('state_id', $this->stateId)->whereNotIn('name', $newDistricts)->delete();
        $this->counts['retained_villager_locations'] = count($retainedVillageIds);
    }

    private function deleteObsoletePhotos(): void
    {
        $disk = Storage::disk('local');
        foreach (array_unique($this->obsoletePhotoPaths) as $path) {
            if (! $path) {
                continue;
            }
            $referenced = false;
            foreach (['tour', 'attraction', 'event', 'accommodation', 'offering', 'local_business'] as $name) {
                if (DB::table($name.'_photos')->where('path', $path)->orWhere('thumbnail_path', $path)->exists()) {
                    $referenced = true;
                    break;
                }
            }
            if (! $referenced) {
                $disk->delete($path);
            }
        }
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
            foreach (array_filter(array_map('trim', explode(',', $row['E'] ?? ''))) as $headquarter) {
                $this->link('district_headquarter', ['headquarter_id' => $this->record('headquarters', ['state_id' => $this->stateId, 'name' => $headquarter]), 'district_id' => $districtId]);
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
            $id = $this->record('villages', ['name' => trim($row['C']), 'district' => $district, 'state' => 'Odisha'], [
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
            $id = $this->listing('accommodations', $name, $district, $this->location($district, $row['C'] ?? $name), [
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
        if (! $existing && $table === 'attractions') {
            $matchingIds = DB::table($table)->join($pivot, $table.'.id', '=', $pivot.'.'.$foreign)
                ->join('villages', $pivot.'.village_id', '=', 'villages.id')
                ->where($table.'.name', $name)->where('villages.state_id', $this->stateId)
                ->distinct()->pluck($table.'.id');
            if ($matchingIds->count() === 1) {
                $existing = $matchingIds->first();
                DB::table($pivot)->where($foreign, $existing)
                    ->whereIn('village_id', DB::table('villages')->where('state_id', $this->stateId)->where('district_id', '!=', $this->districts[$district])->select('id'))
                    ->delete();
                $this->counts['corrected_locations'] = ($this->counts['corrected_locations'] ?? 0) + 1;
            }
        }
        $id = $existing ? (int) $existing : (int) DB::table($table)->insertGetId($attributes + [
            'name' => $name, 'status' => 'approved', 'version' => 1,
            'created_by' => $this->adminId, 'reviewed_by' => $this->adminId,
            'reviewed_at' => now(), 'created_at' => now(), 'updated_at' => now(),
        ]);
        if (! $existing) {
            $this->counts[$table] = ($this->counts[$table] ?? 0) + 1;
        } else {
            DB::table($table)->where('id', $id)->update(array_filter($attributes, fn ($value): bool => $value !== null && $value !== '') + ['updated_at' => now()]);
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
        $source = public_path('images/odisha/'.$singular.'.jpg');
        $image = imagecreatefromjpeg($source);
        $thumbnail = imagescale($image, 360, 360);
        imagedestroy($image);
        ob_start();
        imagejpeg($thumbnail, null, 80);
        $thumbnailBytes = ob_get_clean();
        imagedestroy($thumbnail);
        $path = 'odisha-import/'.$singular.'/'.$id.'.jpg';
        $thumbPath = 'odisha-import/'.$singular.'/'.$id.'-thumbnail.jpg';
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
            foreach (DB::table($name.'_photos')->where('path', 'like', 'odisha-import/%')->get(['path', 'thumbnail_path']) as $photo) {
                $used[$photo->path] = true;
                $used[$photo->thumbnail_path] = true;
            }
        }
        $disk = Storage::disk('local');
        foreach ($disk->allFiles('odisha-import') as $path) {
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
            $this->villages[$key] = $this->record('villages', ['name' => $district, 'district' => $district, 'state' => 'Odisha'],
                ['state_id' => $this->stateId, 'district_id' => $this->districts[$district], 'location_type' => 'Town']);
        }

        return $this->villages[$key];
    }

    private function districtFrom(string $text): string
    {
        $knownLocations = [
            'Rangamatia' => 'Mayurbhanj', 'Kotpad' => 'Koraput', 'Dashamantaput' => 'Koraput',
            'Dasmantpur' => 'Koraput', 'Laxmipur' => 'Koraput', 'Baipariguda' => 'Koraput',
            'Kundra' => 'Koraput', 'Kenduguda' => 'Koraput', 'Potangi' => 'Koraput',
        ];
        foreach ($knownLocations as $location => $district) {
            if (stripos($text, $location) !== false) {
                return $district;
            }
        }
        foreach (array_keys($this->districts) as $district) {
            if (stripos($text, $district) !== false) {
                return $district;
            }
        }
        if (stripos($text, 'Bhubaneswar') !== false || stripos($text, 'Mangalajodi') !== false) {
            return 'Khordha';
        }
        if (stripos($text, 'Konark') !== false) {
            return 'Puri';
        }
        if (stripos($text, 'Baripada') !== false) {
            return 'Mayurbhanj';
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
            if ($attributes !== []) {
                DB::table($table)->where('id', $id)->update(array_filter($attributes, fn ($value): bool => $value !== null && $value !== ''));
            }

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

    private function detail(string $description, string $label, string $value): string
    {
        return trim($description).($value !== '' ? "\n\n".$label.': '.$value : '');
    }

    private function canonicalTransport(string $value, string $mode): array
    {
        $names = $mode === 'airport'
            ? ['Biju Patnaik International Airport' => 'Biju Patnaik International Airport', 'Visakhapatnam Airport' => 'Visakhapatnam Airport', 'Jeypore Airport' => 'Jeypore Airport', 'Jagdalpur Airport' => 'Jagdalpur Airport', 'Netaji Subhas Chandra Bose International Airport' => 'Netaji Subhas Chandra Bose International Airport']
            : ['Koraput Junction' => 'Koraput Junction', 'Jeypore Railway Station' => 'Jeypore Railway Station', 'Baripada Railway Station' => 'Baripada Railway Station', 'Baleshwar Railway Station' => 'Baleshwar Railway Station', 'Kotpad Road' => 'Kotpad Road'];
        $matches = [];
        foreach ($names as $needle => $name) {
            if (stripos($value, $needle) !== false) {
                $matches[$name] = $name;
            }
        }

        return array_values($matches);
    }

    private function short(?string $value, int $limit): ?string
    {
        return $value === null ? null : mb_substr(trim($value), 0, $limit);
    }
}
