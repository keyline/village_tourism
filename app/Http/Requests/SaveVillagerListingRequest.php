<?php

namespace App\Http\Requests;

use App\Models\Listing;
use App\Rules\ListingPhotoInput;
use App\Services\VillagerListings;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class SaveVillagerListingRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $photos = $this->all()['photos'] ?? null;
        if (is_array($photos)) {
            // Multipart fields and files arrive separately; retain their explicit photo indexes.
            ksort($photos, SORT_NUMERIC);
            $this->merge(['photos' => $photos]);
        }
    }

    public function authorize(): bool
    {
        $owner = app(VillagerListings::class)->owner($this);
        if ($this->route('listing') !== null) {
            abort_unless(Listing::query()->where('villager_profile_id', $owner->id)->whereKey($this->route('listing'))->exists(), 404);
        }

        return true;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        abort_if(array_diff(array_keys($this->all()), [
            'type', 'category_id', 'title', 'description', 'price', 'price_unit',
            'photos', 'event_date', 'event_end_date', 'event_venue', 'submission_version', '_method',
        ]) !== [], 422, 'Unexpected listing fields.');

        return [
            'type' => ['required', Rule::in(Listing::TYPES)],
            'category_id' => ['required', 'integer', Rule::exists('categories', 'id')->where('status', 'active')->whereNull('deleted_at')],
            'title' => ['required', 'string', 'min:3', 'max:80'],
            'description' => ['required', 'string', 'min:20', 'max:2000'],
            'price' => ['required', 'integer', 'between:0,10000000'],
            'price_unit' => ['required', Rule::in(Listing::PRICE_UNITS[is_string($this->input('type')) ? $this->input('type') : ''] ?? [])],
            'photos' => ['required', 'array', 'list', 'min:1', 'max:4'],
            'photos.*' => ['required', 'distinct:strict', new ListingPhotoInput],
            'event_date' => ['nullable', 'required_if:type,event', 'prohibited_unless:type,event', 'date', 'after:now'],
            'event_end_date' => ['nullable', 'prohibited_unless:type,event', 'date', 'after:event_date'],
            'event_venue' => ['nullable', 'required_if:type,event', 'prohibited_unless:type,event', 'string', 'min:5', 'max:160'],
            'submission_version' => ['required', 'integer', $this->route('listing') === null ? 'in:0' : 'min:1'],
        ];
    }

    /** @return array<string, string> */
    public function messages(): array
    {
        return ['photos.max' => 'Select up to 4 photos.', 'photos.required' => 'Select at least one photo.'];
    }
}
