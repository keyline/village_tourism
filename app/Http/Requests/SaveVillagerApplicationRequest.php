<?php

namespace App\Http\Requests;

use App\Models\VillagerProfile;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class SaveVillagerApplicationRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->attributes->has('villager_phone');
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        $modern = $this->hasAny(['first_name', 'last_name', 'village_ids', 'villager_type', 'guide_type', 'other_type']);
        $fields = $modern
            ? ['first_name', 'last_name', 'village_ids', 'villager_type', 'guide_type', 'other_type', 'submission_version']
            : ['name', 'address', 'village_id', 'submission_version'];
        abort_if(array_diff(array_keys($this->all()), $fields) !== [], 422, 'Unexpected registration fields.');

        $rules = ['submission_version' => ['required', 'integer', 'min:0']];
        if (! $modern) {
            return $rules + [
                'name' => ['required', 'string', 'max:80'],
                'address' => ['required', 'string', 'min:10', 'max:300'],
                'village_id' => ['required', 'integer', Rule::exists('villages', 'id')->where('status', 'active')],
            ];
        }

        return $rules + [
            'first_name' => ['required', 'string', 'max:40'],
            'last_name' => ['nullable', 'string', 'max:40'],
            'village_ids' => ['required', 'array', 'list', 'min:1'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('status', 'active')],
            'villager_type' => ['required', Rule::in(VillagerProfile::VILLAGER_TYPES)],
            'guide_type' => [Rule::requiredIf($this->input('villager_type') === 'Guide Tour Agency'), 'nullable', Rule::in(VillagerProfile::GUIDE_TYPES)],
            'other_type' => [Rule::requiredIf($this->input('villager_type') === 'Others'), 'nullable', 'string', 'max:100'],
        ];
    }
}
