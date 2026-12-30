@extends('admin.layout')
@section('title', isset($event) ? 'Edit event' : 'Add event')
@section('section-key', 'events')
@section('section-title', 'Events')
@section('content')
@php
    $selectedVillage = isset($event) ? $event->villages->first() : null;
    $selectedState = old('state_id', $selectedVillage?->state_id ?? '');
    $selectedDistrict = old('district_id', $selectedVillage?->district_id ?? '');
    $selectedTimeMode = old('time_mode', $event->time_mode ?? '');
    $months = [1 => 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
@endphp
<x-admin.page-heading :back-url="isset($event) ? route('admin.events.show', $event) : route('admin.events.index')" back-label="Back to events">
    <h1>{{ isset($event) ? 'Edit event' : 'Add event' }}</h1><p class="muted">{{ isset($event) ? "Admin edits keep the current approval status. Enterprise edits require review." : "Enter the event details. Listings created by Admin are approved immediately." }}</p>
    @if (isset($event) && $event->status === 'deactivated')<p class="muted">Saving changes keeps this listing deactivated until you reactivate it.</p>@endif
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($event) ? route('admin.events.update', $event) : route('admin.events.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below. @error('category_id')<p>{{ $message }}</p>@enderror</div>@endif
    @if (isset($event)) @method('PUT')<input type="hidden" name="version" value="{{ $event->version }}"> @endif
    <div class="admin-form-grid">
        <div class="admin-form-full"><x-admin.form-field name="name" label="Event name *" :value="$event->name ?? null" maxlength="150" required /></div>
        <x-admin.description-field id="event-short-description" name="short_description" label="Short description" :value="$event->short_description ?? null" :maxlength="\App\Services\ListingDescription::SHORT_MAX_LENGTH" :rows="2" />
        <x-admin.description-field id="event-description" name="description" label="Long description" :value="$event->description ?? null" :max-words="\App\Rules\MaxWords::DESCRIPTION" :maxlength="10000" :rows="4" :rich-text="true" />
        <div class="admin-form-field"><label for="event-state">State *</label><select id="event-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="event-district">District *</label><select id="event-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <x-admin.multi-select name="village_ids" label="Locations / villages *" :options="$villages" :selected="old('village_ids', isset($event) ? $event->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="event-district" />
        <x-admin.listing-location :record="$event ?? null" :tour="false" />
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Enterprises" :options="$villagers" :selected="old('villager_ids', isset($event) ? $event->villagers->modelKeys() : [])" placeholder="Select enterprises" village-select-name="village_ids" /></div>
        <x-admin.multi-select name="types" label="Type *" :options="$types" :selected="old('types', $event->types ?? [])" placeholder="Select event types" create-name="new_event_type_name" :create-value="old('new_event_type_name')" :create-maxlength="100" />
        <div class="admin-form-field"><label for="event-time-mode">Time range</label><select id="event-time-mode" name="time_mode"><option value="">Select time range</option><option value="dates" @selected($selectedTimeMode === 'dates')>Exact dates</option><option value="months" @selected($selectedTimeMode === 'months')>Months only (no date or year)</option></select>@error('time_mode')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="event-time-fields admin-form-full" data-time-mode="dates">
            <div class="admin-form-field"><label for="event-from-date">From date</label><input id="event-from-date" type="date" name="from_date" value="{{ old('from_date', isset($event) && $event->time_mode === 'dates' ? $event->from_date?->format('Y-m-d') : '') }}">@error('from_date')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="event-to-date">To date</label><input id="event-to-date" type="date" name="to_date" value="{{ old('to_date', isset($event) && $event->time_mode === 'dates' ? $event->to_date?->format('Y-m-d') : '') }}">@error('to_date')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
        <div class="event-time-fields admin-form-full" data-time-mode="months">
            <div class="admin-form-field"><label for="event-from-month">From month</label><select id="event-from-month" name="from_month"><option value="">Select month</option>@foreach ($months as $number => $month)<option value="{{ $number }}" @selected((string) old('from_month', $event->from_month ?? '') === (string) $number)>{{ $month }}</option>@endforeach</select>@error('from_month')<p role="alert">{{ $message }}</p>@enderror</div>
            <div class="admin-form-field"><label for="event-to-month">To month</label><select id="event-to-month" name="to_month"><option value="">Select month</option>@foreach ($months as $number => $month)<option value="{{ $number }}" @selected((string) old('to_month', $event->to_month ?? '') === (string) $number)>{{ $month }}</option>@endforeach</select>@error('to_month')<p role="alert">{{ $message }}</p>@enderror</div>
        </div>
        <small class="muted admin-form-full">Choose the same month twice for a single-month event. Month ranges may cross into the next year.</small>
        <div class="admin-form-field"><label for="event-contact-number">Contact number</label><input id="event-contact-number" type="tel" inputmode="numeric" autocomplete="tel" name="contact_number" maxlength="10" pattern="{{ \App\Rules\PhoneNumber::HTML_PATTERN }}" title="{{ \App\Rules\PhoneNumber::MESSAGE }}" value="{{ old('contact_number', $event->contact_number ?? '') }}">@error('contact_number')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="event-email">Email ID</label><input id="event-email" type="email" name="email" maxlength="254" value="{{ old('email', $event->email ?? '') }}">@error('email')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="event-website">Website</label><input id="event-website" type="url" name="website" maxlength="2048" placeholder="https://example.com" value="{{ old('website', $event->website ?? '') }}">@error('website')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $event ?? null, 'photoRoute' => 'admin.events.photos.show', 'photosLabel' => 'Photos'])</div>
        <div class="admin-form-full">@include('admin.partials.content-videos-form', ['record' => $event ?? null, 'videosLabel' => 'YouTube videos'])</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.events.index') }}">Cancel</a><button class="button" type="submit">{{ isset($event) ? 'Save changes' : 'Add event' }}</button></div>
</form></div>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const state = document.getElementById('event-state');
    const district = document.getElementById('event-district');
    const mode = document.getElementById('event-time-mode');
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    const updateTime = () => {
        document.querySelectorAll('[data-time-mode]').forEach(group => {
            const active = group.dataset.timeMode === mode.value;
            group.hidden = !active;
            group.querySelectorAll('input,select').forEach(input => input.disabled = !active);
        });
    };
    state.addEventListener('change', updateDistricts);
    mode.addEventListener('change', updateTime);
    updateDistricts(); updateTime();
});
</script>
<style>.event-time-fields{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}.event-time-fields[hidden]{display:none}@media(max-width:650px){.event-time-fields{grid-template-columns:1fr}}</style>
@endsection
