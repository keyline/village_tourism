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
    <h1>{{ isset($localBusiness) ? 'Edit local business' : 'Add local business' }}</h1><p class="muted">Enter the business details. Approval is a separate review step.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($localBusiness) ? route('admin.local-businesses.update', $localBusiness) : route('admin.local-businesses.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below.</div>@endif
    @if (isset($localBusiness)) @method('PUT')<input type="hidden" name="version" value="{{ $localBusiness->version }}"> @endif
    <div class="admin-form-grid">
        <x-admin.form-field name="name" label="Local Business name" :value="$localBusiness->name ?? null" maxlength="150" required />
        <x-admin.form-field name="contact_person" label="Contact person" :value="$localBusiness->contact_person ?? null" maxlength="150" required />
        <x-admin.form-field name="contact_number" label="Contact number" :value="$localBusiness->contact_number ?? null" maxlength="30" required />
        <div class="admin-form-field"><label for="local-business-website">Website (optional)</label><input id="local-business-website" type="text" name="website" maxlength="2048" placeholder="www.example.com" value="{{ old('website', $localBusiness->website ?? '') }}">@error('website')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="local-business-description">Description</label><textarea id="local-business-description" name="description" rows="4" maxlength="10000" aria-required="true">{{ old('description', $localBusiness->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="local-business-category">Listing category type</label><select id="local-business-category" name="category_id" required><option value="">Select category</option>@foreach ($categories as $category)<option value="{{ $category->id }}" @selected((string) old('category_id', $localBusiness->category_id ?? $defaultCategoryId) === (string) $category->id)>{{ $category->name }}</option>@endforeach</select>@error('category_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="local-business-type">Offering type</label><select id="local-business-type" name="offering_type_id" required><option value="">Select type</option>@foreach ($offeringTypes as $type)<option value="{{ $type->id }}" @selected((string) old('offering_type_id', $localBusiness->offering_type_id ?? '') === (string) $type->id)>{{ $type->name }}</option>@endforeach</select>@error('offering_type_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="product_category_ids" label="Product categories" :options="$productCategories" :selected="old('product_category_ids', isset($localBusiness) ? $localBusiness->productCategories->modelKeys() : [])" placeholder="Select product categories" /></div>
        <div class="admin-form-field"><label for="local-business-state">State</label><select id="local-business-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="local-business-district">District</label><select id="local-business-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages" :options="$villages" :selected="old('village_ids', isset($localBusiness) ? $localBusiness->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="local-business-district" /></div>
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers (optional)" :options="$villagers" :selected="old('villager_ids', isset($localBusiness) ? $localBusiness->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $localBusiness ?? null, 'photoRoute' => 'admin.local-businesses.photos.show'])</div>
        <div class="admin-form-full"><x-admin.form-field name="youtube_video_url" label="YouTube video link (optional)" type="url" :value="$localBusiness->youtube_video_url ?? null" maxlength="2048" placeholder="https://www.youtube.com/watch?v=..." /></div>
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
@vite('resources/js/local-business-editor.js')
@endsection



