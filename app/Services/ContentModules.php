<?php

namespace App\Services;

use App\Models\Accommodation;
use App\Models\AccommodationType;
use App\Models\Attraction;
use App\Models\AttractionType;
use App\Models\Category;
use App\Models\Community;
use App\Models\Event;
use App\Models\EventType;
use App\Models\LocalBusiness;
use App\Models\Offering;
use App\Models\OfferingType;
use App\Models\ProductCategory;
use App\Models\Taluka;
use App\Models\Tour;
use App\Models\TourType;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class ContentModules
{
    public const MODELS = [
        'tours' => Tour::class,
        'attractions' => Attraction::class,
        'events' => Event::class,
        'accommodations' => Accommodation::class,
        'offerings' => Offering::class,
        'local-businesses' => LocalBusiness::class,
    ];

    public const LABELS = [
        'tours' => 'Tours', 'attractions' => 'Attractions', 'events' => 'Events',
        'accommodations' => 'Accommodations', 'offerings' => 'Offerings', 'local-businesses' => 'Local Businesses',
    ];

    /** @return class-string<Model> */
    public function model(string $module): string
    {
        abort_unless(isset(self::MODELS[$module]), 404);

        return self::MODELS[$module];
    }

    /** @return array<string, mixed> */
    public function validate(Request $request, string $module, ?Model $record): array
    {
        $forms = app(AdminContentForms::class);

        return match ($module) {
            'tours' => $forms->tour($request, $record),
            'attractions' => $forms->attraction($request, $record),
            'events' => $forms->event($request, $record),
            'accommodations' => $forms->accommodation($request, $record),
            'offerings' => $forms->offering($request, $record),
            'local-businesses' => $forms->localBusiness($request, app(LocalBusinessDescription::class), $record),
            default => abort(404),
        };
    }

    /** @return list<string> */
    public function relations(string $module): array
    {
        return ['villages.stateRecord', 'villages.districtRecord', 'photos', ...match ($module) {
            'tours' => ['communities'],
            'accommodations' => ['contacts', 'taluka.state', 'taluka.district'],
            'local-businesses' => ['productCategories', 'offeringTypes'],
            'offerings' => ['offeringTypes'],
            default => [],
        }];
    }

    /** @return array<string, mixed> */
    public function options(string $module): array
    {
        $this->model($module);
        $fields = [$this->field('name', 'Name', 'text', true, 150)];
        if (! in_array($module, ['tours', 'attractions', 'events', 'offerings'], true)) {
            $fields[] = $this->field('category_id', 'Listing category type', 'select', true, options: $this->choices(Category::query()->active()->whereIn('name', Category::LISTING_NAMES)->orderBy('name')->get()));
        }
        if (in_array($module, ['tours', 'attractions'], true)) {
            $fields[] = $this->field('short_description', 'Short description', 'textarea', true, 500);
        }
        if ($module !== 'accommodations') {
            $fields[] = $this->field('description', 'Description', 'textarea', true, 10000);
        }
        if ($module === 'tours') {
            $fields[] = $this->field('community_ids', 'Communities', 'multi', options: $this->choices(Community::query()->where('status', 'active')->orderBy('name')->get()));
        }
        if (in_array($module, ['tours', 'attractions', 'events'], true)) {
            $master = match ($module) {
                'tours' => TourType::class, 'attractions' => AttractionType::class, 'events' => EventType::class,
            };
            $types = $master::query()->where('status', 'active')->orderBy('name')->pluck('name')->all();
            $fields[] = $this->field('types', 'Type', 'multi', true, options: array_map(fn (string $type): array => ['value' => $type, 'label' => $type], $types));
        }
        if ($module === 'tours') {
            $fields[] = $this->field('latitude', 'Latitude', 'number');
            $fields[] = $this->field('longitude', 'Longitude', 'number');
        }
        if ($module === 'events') {
            $fields[] = $this->field('time_mode', 'Event schedule', 'select', true, options: [['value' => 'dates', 'label' => 'Dates'], ['value' => 'months', 'label' => 'Months']]);
            $fields[] = $this->field('from_date', 'From date', 'date', true, when: ['time_mode' => 'dates']);
            $fields[] = $this->field('to_date', 'To date', 'date', true, when: ['time_mode' => 'dates']);
            $months = array_map(fn (int $month): array => ['value' => (string) $month, 'label' => date('F', mktime(0, 0, 0, $month, 1))], range(1, 12));
            $fields[] = $this->field('from_month', 'From month', 'select', true, options: $months, when: ['time_mode' => 'months']);
            $fields[] = $this->field('to_month', 'To month', 'select', true, options: $months, when: ['time_mode' => 'months']);
            $fields[] = $this->field('contact_number', 'Contact number', 'phone', maxLength: 25);
            $fields[] = $this->field('email', 'Email', 'email', maxLength: 254);
        }
        if ($module === 'accommodations') {
            $fields[] = $this->field('accommodation_type_id', 'Accommodation type', 'select', true, options: $this->choices(AccommodationType::query()->where('status', 'active')->orderBy('name')->get()));
            $talukas = Taluka::query()->where('status', 'active')->whereHas('state', fn ($query) => $query->where('status', 'active'))->whereHas('district', fn ($query) => $query->where('status', 'active')->whereColumn('districts.state_id', 'talukas.state_id'))->orderBy('name')->get();
            $fields[] = $this->field('taluka_id', 'Taluka', 'select', true, options: $talukas->map(fn (Taluka $taluka): array => ['value' => (string) $taluka->id, 'label' => $taluka->name, 'district_id' => $taluka->district_id, 'state_id' => $taluka->state_id])->all());
            $fields[] = $this->field('contact_numbers', 'Contact numbers (one per line)', 'contacts');
        }
        if (in_array($module, ['offerings', 'local-businesses'], true)) {
            $fields[] = $this->field('offering_type_ids', 'Offering types', 'multi', true, options: $this->choices(OfferingType::query()->where('status', 'active')->orderBy('name')->get()));
        }
        if ($module === 'offerings') {
            $fields[] = $this->field('location_text', 'Location details', 'text', true, 255);
            $fields[] = $this->field('link', 'Link', 'url', maxLength: 2048);
        }
        if ($module === 'local-businesses') {
            $fields[] = $this->field('product_category_ids', 'Product categories', 'multi', true, options: $this->choices(ProductCategory::query()->where('status', 'active')->orderBy('name')->get()));
            $fields[] = $this->field('contact_person', 'Contact person', 'text', true, 150);
            $fields[] = $this->field('contact_number', 'Contact number', 'phone', true, 30);
        }
        if (in_array($module, ['events', 'local-businesses'], true)) {
            $fields[] = $this->field('website', 'Website', 'url', maxLength: 2048);
        }
        $fields[] = $this->field('youtube_video_urls', 'YouTube videos', 'videos', maxLength: 5);
        $category = match ($module) {
            'tours', 'offerings' => 'Service', 'events' => 'Event', 'accommodations' => 'Accommodation', default => 'Product',
        };

        $defaults = ['time_mode' => 'dates'];
        if (! in_array($module, ['tours', 'attractions', 'events', 'offerings'], true)) {
            $defaults['category_id'] = Category::query()->active()->where('name', $category)->value('id');
        }

        return ['module' => $module, 'label' => self::LABELS[$module], 'singular_label' => Str::singular(self::LABELS[$module]), 'fields' => $fields,
            'village_required' => $module !== 'accommodations',
            'defaults' => $defaults];
    }

    /** @return array<string, mixed> */
    private function field(string $name, string $label, string $kind, bool $required = false, ?int $maxLength = null, array $options = [], array $when = []): array
    {
        return ['name' => $name, 'label' => $label, 'kind' => $kind, 'required' => $required, 'max_length' => $maxLength, 'options' => $options, 'when' => $when];
    }

    /** @return list<array{value: string, label: string}> */
    private function choices(iterable $records): array
    {
        $choices = [];
        foreach ($records as $record) {
            $choices[] = ['value' => (string) $record->id, 'label' => $record->name];
        }

        return $choices;
    }
}
