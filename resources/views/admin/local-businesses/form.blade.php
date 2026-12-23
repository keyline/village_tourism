@extends('admin.layout')
@section('title', isset($localBusiness) ? 'Edit local business' : 'Add local business')
@section('section-key', 'local-businesses')
@section('section-title', 'Local Businesses')
@section('content')
@php
    $selectedVillage = isset($localBusiness) ? $localBusiness->villages->first() : null;
    $selectedState = old('state_id', $selectedVillage?->state_id ?? '');
    $selectedDistrict = old('district_id', $selectedVillage?->district_id ?? '');
@endphp
<x-admin.page-heading :back-url="isset($localBusiness) ? route('admin.local-businesses.show', $localBusiness) : route('admin.local-businesses.index')" back-label="Back to local businesses">
    <h1>{{ isset($localBusiness) ? 'Edit local business' : 'Add local business' }}</h1><p class="muted">{{ isset($localBusiness) ? "Admin edits keep the current approval status. Villager edits require review." : "Enter the business details. Listings created by Admin are approved immediately." }}</p>
    @if (isset($localBusiness) && $localBusiness->status === 'deactivated')<p class="muted">Saving changes keeps this listing deactivated until you reactivate it.</p>@endif
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($localBusiness) ? route('admin.local-businesses.update', $localBusiness) : route('admin.local-businesses.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below. @error('category_id')<p>{{ $message }}</p>@enderror</div>@endif
    @if (isset($localBusiness)) @method('PUT')<input type="hidden" name="version" value="{{ $localBusiness->version }}"> @endif
    <div class="admin-form-grid">
        <x-admin.form-field name="name" label="Local Business name *" :value="$localBusiness->name ?? null" maxlength="150" required />
        <x-admin.form-field name="contact_person" label="Contact person" :value="$localBusiness->contact_person ?? null" maxlength="150" />
        <x-admin.form-field name="contact_number" label="Contact number" type="tel" inputmode="numeric" autocomplete="tel" :value="$localBusiness->contact_number ?? null" maxlength="10" :pattern="\App\Rules\PhoneNumber::HTML_PATTERN" :title="\App\Rules\PhoneNumber::MESSAGE" />
        <div class="admin-form-field"><label for="local-business-website">Website</label><input id="local-business-website" type="text" name="website" maxlength="2048" placeholder="www.example.com" value="{{ old('website', $localBusiness->website ?? '') }}">@error('website')<p role="alert">{{ $message }}</p>@enderror</div>
        <x-admin.description-field id="local-business-short-description" name="short_description" label="Short description" :value="$localBusiness->short_description ?? null" :maxlength="\App\Services\ListingDescription::SHORT_MAX_LENGTH" :rows="2" />
        <x-admin.description-field id="local-business-description" name="description" label="Long description" :value="$localBusiness->description ?? null" :max-words="\App\Rules\MaxWords::DESCRIPTION" :maxlength="10000" :rows="4" :rich-text="true" />
        <x-admin.multi-select name="offering_type_ids" label="Offering type *" :options="$offeringTypes" :selected="old('offering_type_ids', isset($localBusiness) ? $localBusiness->offeringTypes->modelKeys() : [])" placeholder="Select offering types" create-name="new_offering_type_name" :create-value="old('new_offering_type_name')" :create-maxlength="100" />
        <x-admin.multi-select name="product_category_ids" label="Product categories *" :options="$productCategories" :selected="old('product_category_ids', isset($localBusiness) ? $localBusiness->productCategories->modelKeys() : [])" placeholder="Select product categories" create-name="new_product_category_name" :create-value="old('new_product_category_name')" :create-maxlength="100" />
        <div class="admin-form-field"><label for="local-business-state">State *</label><select id="local-business-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="local-business-district">District *</label><select id="local-business-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages *" :options="$villages" :selected="old('village_ids', isset($localBusiness) ? $localBusiness->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="local-business-district" /></div>
        <x-admin.listing-location :record="$localBusiness ?? null" :tour="false" />
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers" :options="$villagers" :selected="old('villager_ids', isset($localBusiness) ? $localBusiness->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $localBusiness ?? null, 'photoRoute' => 'admin.local-businesses.photos.show', 'photosLabel' => 'Photos'])</div>
        <div class="admin-form-full">@include('admin.partials.content-videos-form', ['record' => $localBusiness ?? null, 'videosLabel' => 'YouTube videos'])</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.local-businesses.index') }}">Cancel</a><button class="button" type="submit">{{ isset($localBusiness) ? 'Save changes' : 'Add local business' }}</button></div>
</form></div>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const state = document.getElementById('local-business-state');
    const district = document.getElementById('local-business-district');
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



