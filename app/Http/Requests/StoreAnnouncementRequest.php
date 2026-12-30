<?php

namespace App\Http\Requests;

use App\Models\Event;
use App\Models\VillagerProfile;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class StoreAnnouncementRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->attributes->get('admin_identity')['user']->role === 'super_admin';
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        abort_if(array_diff(array_keys($this->except('_token')), [
            'title', 'message', 'priority', 'target_audiences', 'sending_type', 'state_id', 'district_id',
            'village_ids', 'event_id', 'selected_villager_ids', 'from_date', 'to_date', 'expires_at',
        ]) !== [], 422);

        return [
            'title' => ['required', 'string', 'min:3', 'max:150', 'not_regex:/[<>\pC]/u'],
            'message' => ['required', 'string', 'min:5', 'max:5000', 'not_regex:/[<>\pC]/u'],
            'priority' => ['required', Rule::in(['normal', 'high'])],
            'target_audiences' => ['required', 'array', 'list', 'min:1', 'max:4'],
            'target_audiences.*' => ['required', 'string', 'distinct', Rule::in(['all_users', 'tourists', 'villagers', 'selected_users'])],
            'sending_type' => ['required', Rule::in(['send_now', 'schedule_later'])],
            'state_id' => [Rule::requiredIf($this->filled('district_id')), 'nullable', 'integer', Rule::exists('states', 'id')->where('status', 'active')],
            'district_id' => [Rule::requiredIf($this->filled('village_ids')), 'nullable', 'integer', Rule::exists('districts', 'id')->where('state_id', $this->input('state_id'))->where('status', 'active')],
            'village_ids' => [Rule::requiredIf($this->selectsUsers() || $this->filled('event_id')), 'array', 'list', 'max:100'],
            'village_ids.*' => ['required', 'integer', 'distinct', Rule::exists('villages', 'id')->where('state_id', $this->input('state_id'))->where('district_id', $this->input('district_id'))->where('status', 'active')],
            'event_id' => ['nullable', 'integer', Rule::exists('events', 'id')->where('status', 'approved')],
            'selected_villager_ids' => [Rule::requiredIf($this->selectsUsers()), Rule::prohibitedIf(! $this->selectsUsers()), 'array', 'list', 'max:500'],
            'selected_villager_ids.*' => ['required', 'integer', 'distinct', 'exists:villager_profiles,id'],
            'from_date' => ['required_if:sending_type,schedule_later', 'prohibited_unless:sending_type,schedule_later', 'date_format:Y-m-d'],
            'to_date' => ['required_if:sending_type,schedule_later', 'prohibited_unless:sending_type,schedule_later', 'date_format:Y-m-d', 'after_or_equal:from_date'],
            'expires_at' => ['required', 'date_format:Y-m-d\TH:i'],
        ];
    }

    /** @return array<int, callable(Validator): void> */
    public function after(): array
    {
        return [function (Validator $validator): void {
            if ($validator->errors()->hasAny(['sending_type', 'from_date', 'to_date', 'expires_at'])) {
                return;
            }

            $expiry = CarbonImmutable::createFromFormat('Y-m-d\TH:i', $this->input('expires_at'), 'Asia/Kolkata');
            $now = CarbonImmutable::now('Asia/Kolkata');
            if ($this->input('sending_type') === 'schedule_later') {
                $from = CarbonImmutable::parse($this->input('from_date'), 'Asia/Kolkata')->startOfDay();
                $until = CarbonImmutable::parse($this->input('to_date'), 'Asia/Kolkata')->endOfDay();
                if ($from->lessThanOrEqualTo($now)) {
                    $validator->errors()->add('from_date', 'Choose a future start date.');
                }
                if ($expiry->lessThanOrEqualTo($until)) {
                    $validator->errors()->add('expires_at', 'Expiry must be after the scheduled To Date.');
                }
            } elseif ($expiry->lessThanOrEqualTo($now)) {
                $validator->errors()->add('expires_at', 'Expiry must be in the future.');
            }

            if ($this->filled('event_id') && ! $validator->errors()->hasAny(['event_id', 'village_ids', 'village_ids.*'])) {
                $eventMatchesVillage = Event::query()->whereKey($this->integer('event_id'))
                    ->whereHas('villages', fn ($query) => $query->whereIn('villages.id', $this->input('village_ids', [])))->exists();
                if (! $eventMatchesVillage) {
                    $validator->errors()->add('event_id', 'Choose an event linked to a selected village.');
                }
            }

            if ($this->selectsUsers() && ! $validator->errors()->hasAny(['selected_villager_ids', 'selected_villager_ids.*', 'village_ids', 'village_ids.*'])) {
                $ids = $this->input('selected_villager_ids', []);
                $villageIds = $this->input('village_ids', []);
                $activeCount = VillagerProfile::query()->whereKey($ids)->where('approval_status', 'approved')
                    ->whereHas('user', fn ($query) => $query->where('role', 'villager')->where('is_active', true))
                    ->where(function ($query) use ($villageIds): void {
                        $query->whereIn('village_id', $villageIds)
                            ->orWhereHas('villages', fn ($villages) => $villages->whereIn('villages.id', $villageIds));
                    })->count();
                if ($activeCount !== count($ids)) {
                    $validator->errors()->add('selected_villager_ids', 'Choose approved, active enterprises linked to the selected villages.');
                }
            }
        }];
    }

    /** @return array<string, string> */
    public function attributes(): array
    {
        return ['selected_villager_ids' => 'selected enterprises', 'selected_villager_ids.*' => 'selected enterprise'];
    }

    private function selectsUsers(): bool
    {
        $audiences = $this->input('target_audiences', []);

        return is_array($audiences) && in_array('selected_users', $audiences, true);
    }
}
