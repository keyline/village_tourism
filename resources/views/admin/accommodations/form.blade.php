@extends('admin.layout')
@section('title', isset($accommodation) ? 'Edit accommodation' : 'Add accommodation')
@section('section-key', 'accommodations')
@section('section-title', 'Accommodations')
@section('content')
@php
    $selectedVillage = isset($accommodation) ? $accommodation->villages->first() : null;
    $selectedState = old('state_id', $accommodation->taluka?->state_id ?? $selectedVillage?->state_id ?? '');
    $selectedDistrict = old('district_id', $accommodation->taluka?->district_id ?? $selectedVillage?->district_id ?? '');
    $selectedTaluka = old('taluka_id', $accommodation->taluka_id ?? '');
    $selectedContacts = old('contact_numbers', isset($accommodation) ? $accommodation->contacts->pluck('number')->all() : []);
@endphp
<x-admin.page-heading :back-url="isset($accommodation) ? route('admin.accommodations.show', $accommodation) : route('admin.accommodations.index')" back-label="Back to accommodations">
    <h1>{{ isset($accommodation) ? 'Edit accommodation' : 'Add accommodation' }}</h1><p class="muted">{{ isset($accommodation) ? "Admin edits keep the current approval status. Enterprise edits require review." : "Enter the accommodation details. Listings created by Admin are approved immediately." }}</p>
    @if (isset($accommodation) && $accommodation->status === 'deactivated')<p class="muted">Saving changes keeps this listing deactivated until you reactivate it.</p>@endif
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($accommodation) ? route('admin.accommodations.update', $accommodation) : route('admin.accommodations.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below. @error('category_id')<p>{{ $message }}</p>@enderror</div>@endif
    @if (isset($accommodation)) @method('PUT')<input type="hidden" name="version" value="{{ $accommodation->version }}"> @endif
    <div class="admin-form-grid">
        <div class="admin-form-full"><x-admin.form-field name="name" label="Hotel / accommodation name *" :value="$accommodation->name ?? null" maxlength="150" required /></div>
        <x-admin.description-field id="accommodation-short-description" name="short_description" label="Short description" :value="$accommodation->short_description ?? null" :maxlength="\App\Services\ListingDescription::SHORT_MAX_LENGTH" :rows="2" />
        <x-admin.description-field id="accommodation-description" name="description" label="Long description" :value="$accommodation->description ?? null" :max-words="\App\Rules\MaxWords::DESCRIPTION" :maxlength="10000" :rows="4" :rich-text="true" />
        <div class="admin-form-field admin-form-full"><label for="accommodation-type">Accommodation type *</label><select id="accommodation-type" name="accommodation_type_id" required><option value="">Select type</option>@foreach ($accommodationTypes as $type)<option value="{{ $type->id }}" @selected((string) old('accommodation_type_id', $accommodation->accommodation_type_id ?? '') === (string) $type->id)>{{ $type->name }}</option>@endforeach</select>@error('accommodation_type_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="accommodation-state">State *</label><select id="accommodation-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="accommodation-district">District *</label><select id="accommodation-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="accommodation-taluka">Taluka/Block</label><select id="accommodation-taluka" name="taluka_id"><option value="">Select Taluka/Block</option>@foreach ($talukas as $taluka)<option value="{{ $taluka->id }}" data-district-id="{{ $taluka->district_id }}" @selected((string) $selectedTaluka === (string) $taluka->id)>{{ $taluka->name }}</option>@endforeach</select>@error('taluka_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages *" :options="$villages" :selected="old('village_ids', isset($accommodation) ? $accommodation->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="accommodation-district" /></div>
        <x-admin.listing-location :record="$accommodation ?? null" :tour="false" />
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Enterprises" :options="$villagers" :selected="old('villager_ids', isset($accommodation) ? $accommodation->villagers->modelKeys() : [])" placeholder="Select enterprises" village-select-name="village_ids" /></div>
        <div class="admin-form-field admin-form-full"><label for="accommodation-contact-input">Contact numbers</label>
            <div id="accommodation-contact-tags" class="accommodation-contact-tags">@foreach ($selectedContacts as $number)<span class="accommodation-contact-tag"><span>{{ $number }}</span><input type="hidden" name="contact_numbers[]" value="{{ $number }}"><button type="button" aria-label="Remove contact {{ $number }}">&times;</button></span>@endforeach</div>
            <div class="accommodation-contact-entry"><input id="accommodation-contact-input" type="tel" inputmode="numeric" autocomplete="tel" maxlength="10" pattern="{{ \App\Rules\PhoneNumber::HTML_PATTERN }}" title="{{ \App\Rules\PhoneNumber::MESSAGE }}" placeholder="Enter a contact number"><button class="button secondary" id="accommodation-contact-add" type="button">Add number</button></div>
            <small class="muted">Add each contact number separately. Up to 10 numbers; leave empty if none is available.</small>
            @error('contact_numbers')<p role="alert">{{ $message }}</p>@enderror @error('contact_numbers.*')<p role="alert">{{ $message }}</p>@enderror
        </div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $accommodation ?? null, 'photoRoute' => 'admin.accommodations.photos.show', 'photosLabel' => 'Photos'])</div>
        <div class="admin-form-full">@include('admin.partials.content-videos-form', ['record' => $accommodation ?? null, 'videosLabel' => 'YouTube videos'])</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.accommodations.index') }}">Cancel</a><button class="button" type="submit">{{ isset($accommodation) ? 'Save changes' : 'Add accommodation' }}</button></div>
</form></div>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const state = document.getElementById('accommodation-state');
    const district = document.getElementById('accommodation-district');
    const taluka = document.getElementById('accommodation-taluka');
    const updateTalukas = () => {
        [...taluka.options].forEach(option => { if (option.value) option.hidden = option.dataset.districtId !== district.value; });
        if (taluka.selectedOptions[0]?.hidden) taluka.value = '';
        taluka.disabled = !district.value;
    };
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        updateTalukas();
    };
    state.addEventListener('change', updateDistricts);
    district.addEventListener('change', updateTalukas);
    updateDistricts();

    const input = document.getElementById('accommodation-contact-input');
    const tags = document.getElementById('accommodation-contact-tags');
    const add = () => {
        const number = input.value.trim();
        input.value = number;
        if (!number || number.length > 10 || !input.checkValidity()) { input.setCustomValidity(@json(\App\Rules\PhoneNumber::MESSAGE)); input.reportValidity(); return; }
        if ([...tags.querySelectorAll('input[name="contact_numbers[]"]')].some(field => field.value === number)) { input.setCustomValidity('This number has already been added.'); input.reportValidity(); return; }
        if (tags.children.length >= 10) { input.setCustomValidity('You can add up to 10 contact numbers.'); input.reportValidity(); return; }
        const tag = document.createElement('span'); tag.className = 'accommodation-contact-tag';
        const label = document.createElement('span'); label.textContent = number;
        const hidden = document.createElement('input'); hidden.type = 'hidden'; hidden.name = 'contact_numbers[]'; hidden.value = number;
        const remove = document.createElement('button'); remove.type = 'button'; remove.setAttribute('aria-label', 'Remove contact ' + number); remove.textContent = '×';
        tag.append(label, hidden, remove); tags.append(tag); input.value = ''; input.setCustomValidity(''); input.focus();
    };
    document.getElementById('accommodation-contact-add').addEventListener('click', add);
    input.addEventListener('input', () => input.setCustomValidity(''));
    input.addEventListener('keydown', event => { if (event.key === 'Enter' || event.key === ',') { event.preventDefault(); add(); } });
    tags.addEventListener('click', event => { if (event.target.closest('button')) event.target.closest('.accommodation-contact-tag').remove(); });
    input.form.addEventListener('submit', event => { if (input.value.trim()) { event.preventDefault(); add(); if (!input.value.trim()) input.form.requestSubmit(); } });
});
</script>
<style>.accommodation-contact-tags{display:flex;flex-wrap:wrap;gap:8px;margin:8px 0}.accommodation-contact-tag{display:inline-flex;align-items:center;gap:7px;padding:6px 9px;background:#e9f2e8;border:1px solid #c8d9c8;border-radius:6px}.accommodation-contact-tag button{border:0;background:none;cursor:pointer;color:#7b2f2f;font-size:1.2rem}.accommodation-contact-entry{display:flex;gap:10px;flex-wrap:wrap}.accommodation-contact-entry input{flex:1;min-width:0}</style>
@endsection
