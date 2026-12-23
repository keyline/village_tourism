@extends('admin.layout')
@section('title', isset($offering) ? 'Edit offering' : 'Add offering')
@section('section-key', 'offerings')
@section('section-title', 'Offerings')
@section('content')
@php
    $selectedVillage = isset($offering) ? $offering->villages->first() : null;
    $selectedState = old('state_id', $selectedVillage?->state_id ?? '');
    $selectedDistrict = old('district_id', $selectedVillage?->district_id ?? '');
@endphp
<x-admin.page-heading :back-url="isset($offering) ? route('admin.offerings.show', $offering) : route('admin.offerings.index')" back-label="Back to offerings">
    <h1>{{ isset($offering) ? 'Edit offering' : 'Add offering' }}</h1><p class="muted">{{ isset($offering) ? "Admin edits keep the current approval status. Villager edits require review." : "Enter the offering details. Listings created by Admin are approved immediately." }}</p>
    @if (isset($offering) && $offering->status === 'deactivated')<p class="muted">Saving changes keeps this listing deactivated until you reactivate it.</p>@endif
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($offering) ? route('admin.offerings.update', $offering) : route('admin.offerings.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below. @error('category_id')<p>{{ $message }}</p>@enderror</div>@endif
    @if (isset($offering)) @method('PUT')<input type="hidden" name="version" value="{{ $offering->version }}"> @endif
    <div class="admin-form-grid">
        <div class="admin-form-full"><x-admin.form-field name="name" label="Offering name *" :value="$offering->name ?? null" maxlength="150" required /></div>
        <x-admin.description-field id="offering-short-description" name="short_description" label="Short description" :value="$offering->short_description ?? null" :maxlength="\App\Services\ListingDescription::SHORT_MAX_LENGTH" :rows="2" />
        <x-admin.description-field id="offering-description" name="description" label="Long description" :value="$offering->description ?? null" :max-words="\App\Rules\MaxWords::DESCRIPTION" :maxlength="10000" :rows="4" :rich-text="true" />
        <div class="admin-form-full"><x-admin.multi-select name="offering_type_ids" label="Offering type *" :options="$offeringTypes" :selected="old('offering_type_ids', isset($offering) ? $offering->offeringTypes->modelKeys() : [])" placeholder="Select offering types" create-name="new_offering_type_name" :create-value="old('new_offering_type_name')" :create-maxlength="100" /></div>
        <div class="admin-form-field"><label for="offering-state">State *</label><select id="offering-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="offering-district">District *</label><select id="offering-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages *" :options="$villages" :selected="old('village_ids', isset($offering) ? $offering->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="offering-district" /></div>
        <x-admin.listing-location :record="$offering ?? null" :tour="false" />
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers" :options="$villagers" :selected="old('villager_ids', isset($offering) ? $offering->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        <div class="admin-form-field"><label for="offering-location-text">Location details</label><input id="offering-location-text" type="text" name="location_text" maxlength="255" value="{{ old('location_text', $offering->location_text ?? '') }}" placeholder="e.g. Kotpad / Girla">@error('location_text')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="offering-link">Link</label><input id="offering-link" type="url" name="link" maxlength="2048" placeholder="https://example.com" value="{{ old('link', $offering->link ?? '') }}">@error('link')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $offering ?? null, 'photoRoute' => 'admin.offerings.photos.show', 'photosLabel' => 'Photos'])</div>
        <div class="admin-form-full">@include('admin.partials.content-videos-form', ['record' => $offering ?? null, 'videosLabel' => 'YouTube videos'])</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.offerings.index') }}">Cancel</a><button class="button" type="submit">{{ isset($offering) ? 'Save changes' : 'Add offering' }}</button></div>
</form></div>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const state = document.getElementById('offering-state');
    const district = document.getElementById('offering-district');
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    state.addEventListener('change', updateDistricts);
    updateDistricts();
});
</script>
@endsection
