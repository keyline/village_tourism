<?php

namespace App\Services;

use App\Models\Accommodation;
use App\Models\Attraction;
use App\Models\Category;
use App\Models\Event;
use App\Models\LocalBusiness;
use App\Models\Offering;
use App\Models\Tour;
use App\Rules\MaxWords;
use App\Rules\PhoneNumber;
use App\Rules\YouTubeVideoUrl;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AdminContentForms
{
    public function tour(Request $request, ?Tour $tour = null): array
    {
        $this->assignCategory($request, 'Service', $tour?->category_id);
        abort_if(array_diff(array_keys($request->except('_token', '_method', 'latitude', 'longitude')), ['name', 'short_description', 'description', 'category_id', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'community_ids', 'new_community_name', 'types', 'new_tour_type_name', 'version', 'youtube_video_urls', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            ...$this->coordinateRules($request, $tour),
            'youtube_video_urls' => ['nullable', 'array', 'list', 'max:5'],
            'youtube_video_urls.*' => ['required', 'string', 'url', 'max:2048', 'distinct', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'short_description' => ['nullable', 'string', 'max:'.ListingDescription::SHORT_MAX_LENGTH],
            'description' => ['nullable', 'string', 'max:10000', new MaxWords(MaxWords::DESCRIPTION, html: true)],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'community_ids' => ['sometimes', 'array', 'list'],
            'community_ids.*' => ['required', 'integer', 'distinct', Rule::exists('communities', 'id')->where('status', 'active')],
            'new_community_name' => ['nullable', 'string', 'min:2', 'max:150', 'not_regex:/[<>\pC]/u'],
            'types' => [Rule::requiredIf(! $request->filled('new_tour_type_name')), 'array', 'list'],
            'types.*' => ['required', 'string', 'distinct', Rule::exists('tour_types', 'name')->where('status', 'active')],
            'new_tour_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'version' => [$tour ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        $data = $this->sanitizeDescription($data, required: false);

        return [
            'attributes' => collect($data)->only(['latitude', 'longitude', 'name', 'short_description', 'description', 'category_id', 'types', 'youtube_video_urls'])->all(),
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
            'community_ids' => $data['community_ids'] ?? [],
            'new_community_name' => $data['new_community_name'] ?? null,
            'new_tour_type_name' => $data['new_tour_type_name'] ?? null,
        ];
    }

    public function attraction(Request $request, ?Attraction $attraction = null): array
    {
        abort_if(array_diff(array_keys($request->except('_token', '_method', 'latitude', 'longitude')), ['name', 'short_description', 'description', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'types', 'new_attraction_type_name', 'version', 'youtube_video_urls', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            ...$this->coordinateRules($request, $attraction),
            'youtube_video_urls' => ['nullable', 'array', 'list', 'max:5'],
            'youtube_video_urls.*' => ['required', 'string', 'url', 'max:2048', 'distinct', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'short_description' => ['nullable', 'string', 'max:'.ListingDescription::SHORT_MAX_LENGTH],
            'description' => ['nullable', 'string', 'max:10000', new MaxWords(MaxWords::DESCRIPTION, html: true)],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'types' => [Rule::requiredIf(! $request->filled('new_attraction_type_name')), 'array', 'list'],
            'types.*' => ['required', 'string', 'distinct', Rule::exists('attraction_types', 'name')->where('status', 'active')],
            'new_attraction_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'version' => [$attraction ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        $data = $this->sanitizeDescription($data, required: false);

        return [
            'attributes' => collect($data)->only(['latitude', 'longitude', 'name', 'short_description', 'description', 'types', 'youtube_video_urls'])->all(),
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
            'new_attraction_type_name' => $data['new_attraction_type_name'] ?? null,
        ];
    }

    public function event(Request $request, ?Event $event = null): array
    {
        $this->assignCategory($request, 'Event', $event?->category_id);
        abort_if(array_diff(array_keys($request->except('_token', '_method', 'latitude', 'longitude')), ['name', 'short_description', 'description', 'category_id', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'types', 'new_event_type_name', 'time_mode', 'from_date', 'to_date', 'from_month', 'to_month', 'contact_number', 'email', 'website', 'version', 'youtube_video_urls', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            ...$this->coordinateRules($request, $event),
            'youtube_video_urls' => ['nullable', 'array', 'list', 'max:5'],
            'youtube_video_urls.*' => ['required', 'string', 'url', 'max:2048', 'distinct', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'short_description' => ['nullable', 'string', 'max:'.ListingDescription::SHORT_MAX_LENGTH],
            'description' => ['nullable', 'string', 'max:10000', new MaxWords(MaxWords::DESCRIPTION, html: true)],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'types' => [Rule::requiredIf(! $request->filled('new_event_type_name')), 'array', 'list'],
            'types.*' => ['required', 'string', 'distinct', Rule::exists('event_types', 'name')->where('status', 'active')],
            'new_event_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'time_mode' => ['nullable', Rule::in(['dates', 'months'])],
            'from_date' => ['nullable', 'prohibited_unless:time_mode,dates', 'date_format:Y-m-d', 'before_or_equal:to_date'],
            'to_date' => ['nullable', 'prohibited_unless:time_mode,dates', 'date_format:Y-m-d', 'after_or_equal:from_date'],
            'from_month' => ['nullable', 'prohibited_unless:time_mode,months', 'integer', 'between:1,12'],
            'to_month' => ['nullable', 'prohibited_unless:time_mode,months', 'integer', 'between:1,12'],
            'contact_number' => ['nullable', 'string', 'max:25', new PhoneNumber],
            'email' => ['nullable', 'email:rfc', 'max:254'],
            'website' => ['nullable', 'url', 'starts_with:http://,https://', 'max:2048'],
            'version' => [$event ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        $data = $this->sanitizeDescription($data, required: false);

        return [
            'attributes' => [
                ...collect($data)->only(['latitude', 'longitude', 'name', 'short_description', 'description', 'category_id', 'types', 'time_mode', 'contact_number', 'email', 'website', 'youtube_video_urls'])->all(),
                'time_mode' => $data['time_mode'] ?? null,
                'from_date' => ($data['time_mode'] ?? null) === 'dates' ? ($data['from_date'] ?? null) : null,
                'to_date' => ($data['time_mode'] ?? null) === 'dates' ? ($data['to_date'] ?? null) : null,
                'from_month' => ($data['time_mode'] ?? null) === 'months' ? ($data['from_month'] ?? null) : null,
                'to_month' => ($data['time_mode'] ?? null) === 'months' ? ($data['to_month'] ?? null) : null,
            ],
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
            'new_event_type_name' => $data['new_event_type_name'] ?? null,
        ];
    }

    public function accommodation(Request $request, ?Accommodation $accommodation = null): array
    {
        $this->assignCategory($request, 'Accommodation', $accommodation?->category_id);
        abort_if(array_diff(array_keys($request->except('_token', '_method', 'latitude', 'longitude')), ['name', 'short_description', 'description', 'category_id', 'accommodation_type_id', 'state_id', 'district_id', 'taluka_id', 'village_ids', 'villager_ids', 'contact_numbers', 'version', 'youtube_video_urls', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            ...$this->coordinateRules($request, $accommodation),
            'youtube_video_urls' => ['nullable', 'array', 'list', 'max:5'],
            'youtube_video_urls.*' => ['required', 'string', 'url', 'max:2048', 'distinct', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'short_description' => ['nullable', 'string', 'max:'.ListingDescription::SHORT_MAX_LENGTH],
            'description' => ['nullable', 'string', 'max:10000', new MaxWords(MaxWords::DESCRIPTION, html: true)],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'accommodation_type_id' => ['required', 'integer', Rule::exists('accommodation_types', 'id')->where('status', 'active')],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'taluka_id' => ['nullable', 'integer', Rule::exists('talukas', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'contact_numbers' => ['sometimes', 'array', 'list', 'max:10'],
            'contact_numbers.*' => ['required', 'string', 'distinct', 'max:25', new PhoneNumber],
            'version' => [$accommodation ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        $data = $this->sanitizeDescription($data, required: false);

        return [
            'attributes' => collect($data)->only(['latitude', 'longitude', 'name', 'short_description', 'description', 'category_id', 'accommodation_type_id', 'taluka_id', 'youtube_video_urls'])->all(),
            'contact_numbers' => $data['contact_numbers'] ?? [],
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
        ];
    }

    public function offering(Request $request, ?Offering $offering = null): array
    {
        $this->assignCategory($request, 'Service', $offering?->category_id);
        abort_if(array_diff(array_keys($request->except('_token', '_method', 'latitude', 'longitude')), ['name', 'short_description', 'description', 'location_text', 'link', 'category_id', 'offering_type_ids', 'new_offering_type_name', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'version', 'youtube_video_urls', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $data = $request->validate([
            'latitude' => ['sometimes', 'nullable', 'required_with:longitude', 'numeric', 'between:-90,90'],
            'longitude' => ['sometimes', 'nullable', 'required_with:latitude', 'numeric', 'between:-180,180'],
            'youtube_video_urls' => ['nullable', 'array', 'list', 'max:5'],
            'youtube_video_urls.*' => ['required', 'string', 'url', 'max:2048', 'distinct', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'short_description' => ['nullable', 'string', 'max:'.ListingDescription::SHORT_MAX_LENGTH],
            'description' => ['nullable', 'string', 'max:10000', new MaxWords(MaxWords::DESCRIPTION, html: true)],
            'location_text' => ['nullable', 'string', 'max:255'],
            'link' => ['nullable', 'url', 'starts_with:http://,https://', 'max:2048'],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'offering_type_ids' => [Rule::requiredIf(! $request->filled('new_offering_type_name')), 'array', 'list'],
            'offering_type_ids.*' => ['required', 'integer', 'distinct', Rule::exists('offering_types', 'id')->where('status', 'active')],
            'new_offering_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'version' => [$offering ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);

        $data = $this->sanitizeDescription($data, required: false);

        return [
            'attributes' => collect($data)->only(['latitude', 'longitude', 'name', 'short_description', 'description', 'location_text', 'link', 'category_id', 'youtube_video_urls'])->all(),
            'offering_type_ids' => $data['offering_type_ids'] ?? [],
            'new_offering_type_name' => $data['new_offering_type_name'] ?? null,
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
        ];
    }

    public function localBusiness(Request $request, ListingDescription $descriptions, ?LocalBusiness $localBusiness = null): array
    {
        $this->assignCategory($request, 'Product', $localBusiness?->category_id);
        abort_if(array_diff(array_keys($request->except('_token', '_method', 'latitude', 'longitude')), ['name', 'short_description', 'description', 'contact_person', 'contact_number', 'website', 'category_id', 'offering_type_ids', 'new_offering_type_name', 'product_category_ids', 'new_product_category_name', 'state_id', 'district_id', 'village_ids', 'villager_ids', 'version', 'youtube_video_urls', 'photos', 'remove_photo_ids', 'existing_photo_descriptions']) !== [], 422);
        $website = trim((string) $request->input('website', ''));
        if ($website !== '' && preg_match('/^[a-z0-9-]+(?:\.[a-z0-9-]+)+(?:\:[0-9]+)?(?:[\/?#].*)?$/i', $website)) {
            $request->merge(['website' => 'https://'.$website]);
        }
        $data = $request->validate([
            'latitude' => ['sometimes', 'nullable', 'required_with:longitude', 'numeric', 'between:-90,90'],
            'longitude' => ['sometimes', 'nullable', 'required_with:latitude', 'numeric', 'between:-180,180'],
            'youtube_video_urls' => ['nullable', 'array', 'list', 'max:5'],
            'youtube_video_urls.*' => ['required', 'string', 'url', 'max:2048', 'distinct', new YouTubeVideoUrl],
            'name' => ['required', 'string', 'max:150'],
            'short_description' => ['nullable', 'string', 'max:'.ListingDescription::SHORT_MAX_LENGTH],
            'description' => ['nullable', 'string', 'max:10000', new MaxWords(MaxWords::DESCRIPTION, html: true)],
            'contact_person' => ['nullable', 'string', 'max:150'],
            'contact_number' => ['nullable', 'string', 'max:30', new PhoneNumber],
            'website' => ['nullable', 'url', 'starts_with:http://,https://', 'max:2048'],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereIn('name', Category::LISTING_NAMES)],
            'offering_type_ids' => [Rule::requiredIf(! $request->filled('new_offering_type_name')), 'array', 'list'],
            'offering_type_ids.*' => ['required', 'integer', 'distinct', Rule::exists('offering_types', 'id')->where('status', 'active')],
            'new_offering_type_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'product_category_ids' => [Rule::requiredIf(! $request->filled('new_product_category_name')), 'array', 'list'],
            'product_category_ids.*' => ['required', 'integer', 'distinct', Rule::exists('product_categories', 'id')->where('status', 'active')],
            'new_product_category_name' => ['nullable', 'string', 'min:2', 'max:100', 'not_regex:/[<>\pC]/u'],
            'state_id' => ['required', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => ['required', 'integer', Rule::exists('districts', 'id')->where('state_id', $request->input('state_id'))->where('status', 'active')],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $request->input('state_id'))->where('district_id', $request->input('district_id'))->where('status', 'active')],
            'version' => [$localBusiness ? 'required' : 'prohibited', 'integer', 'min:1'],
        ]);
        if (isset($data['description'])) {
            $description = $descriptions->sanitize($data['description']);
            if (preg_replace('/[\s\x{00A0}]+/u', '', html_entity_decode(strip_tags($description), ENT_QUOTES | ENT_HTML5, 'UTF-8')) === '') {
                if (preg_replace('/[\s\x{00A0}]+/u', '', html_entity_decode(strip_tags($data['description']), ENT_QUOTES | ENT_HTML5, 'UTF-8')) !== '') {
                    throw ValidationException::withMessages(['description' => 'Enter a description with text.']);
                }
                $description = null;
            }
            $data['description'] = $description;
        }

        return [
            'attributes' => collect($data)->only(['latitude', 'longitude', 'name', 'short_description', 'description', 'contact_person', 'contact_number', 'website', 'category_id', 'youtube_video_urls'])->all(),
            'village_ids' => $data['village_ids'],
            'villager_ids' => app(AdminVillagerAssignments::class)->validatedIds($request, $data['village_ids']),
            'offering_type_ids' => $data['offering_type_ids'] ?? [],
            'new_offering_type_name' => $data['new_offering_type_name'] ?? null,
            'product_category_ids' => $data['product_category_ids'] ?? [],
            'new_product_category_name' => $data['new_product_category_name'] ?? null,
        ];
    }

    /** @return array<string, array<int, mixed>> */
    private function coordinateRules(Request $request, ?Model $record): array
    {
        $required = $record === null || (($request->exists('latitude') || $request->exists('longitude'))
            && ($record->latitude !== null || $record->longitude !== null));

        return [
            'latitude' => [Rule::requiredIf($required), 'nullable', 'required_with:longitude', 'numeric', 'between:-90,90'],
            'longitude' => [Rule::requiredIf($required), 'nullable', 'required_with:latitude', 'numeric', 'between:-180,180'],
        ];
    }

    /** @param array<string, mixed> $data @return array<string, mixed> */
    private function sanitizeDescription(array $data, bool $required): array
    {
        if (! array_key_exists('description', $data) || $data['description'] === null) {
            return $data;
        }
        $descriptions = app(ListingDescription::class);
        $html = $descriptions->sanitize($data['description']);
        if (preg_replace('/[\s\x{00A0}]+/u', '', $descriptions->plainText($html)) === '') {
            if ($required) {
                throw ValidationException::withMessages(['description' => 'Enter a description with text.']);
            }
            $data['description'] = null;
        } else {
            $data['description'] = str_contains($data['description'], '<') ? $html : trim($data['description']);
        }

        return $data;
    }

    private function assignCategory(Request $request, string $name, ?int $existingId): void
    {
        $id = $existingId ?? Category::query()->where('name', $name)->value('id');
        if ($id === null || ! Category::query()->active()->whereKey($id)->whereIn('name', Category::LISTING_NAMES)->exists()) {
            throw ValidationException::withMessages(['category_id' => 'The assigned listing category is unavailable. Enable it in Master > Categories before submitting.']);
        }
        $request->merge(['category_id' => $id]);
    }
}
