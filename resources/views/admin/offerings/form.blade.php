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
    <h1>{{ isset($offering) ? 'Edit offering' : 'Add offering' }}</h1><p class="muted">Enter the offering details. Approval is a separate review step.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($offering) ? route('admin.offerings.update', $offering) : route('admin.offerings.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below.</div>@endif
    @if (isset($offering)) @method('PUT')<input type="hidden" name="version" value="{{ $offering->version }}"> @endif
    <div class="admin-form-grid">
        <div class="admin-form-full"><x-admin.form-field name="name" label="Offering name" :value="$offering->name ?? null" maxlength="150" required /></div>
        <div class="admin-form-field admin-form-full"><label for="offering-description">Description</label><textarea id="offering-description" name="description" rows="4" maxlength="10000" required>{{ old('description', $offering->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="offering-category">Listing category type</label><select id="offering-category" name="category_id" required><option value="">Select category</option>@foreach ($categories as $category)<option value="{{ $category->id }}" @selected((string) old('category_id', $offering->category_id ?? $defaultCategoryId) === (string) $category->id)>{{ $category->name }}</option>@endforeach</select>@error('category_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="offering-type">Offering type</label><select id="offering-type" name="offering_type_id" required><option value="">Select type</option>@foreach ($offeringTypes as $type)<option value="{{ $type->id }}" @selected((string) old('offering_type_id', $offering->offering_type_id ?? '') === (string) $type->id)>{{ $type->name }}</option>@endforeach</select>@error('offering_type_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="offering-state">State</label><select id="offering-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="offering-district">District</label><select id="offering-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages" :options="$villages" :selected="old('village_ids', isset($offering) ? $offering->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="offering-district" /></div>
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers (optional)" :options="$villagers" :selected="old('villager_ids', isset($offering) ? $offering->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        <div class="admin-form-field"><label for="offering-location-text">Location details</label><input id="offering-location-text" type="text" name="location_text" maxlength="255" value="{{ old('location_text', $offering->location_text ?? '') }}" placeholder="e.g. Kotpad / Girla" required>@error('location_text')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="offering-link">Link (optional)</label><input id="offering-link" type="url" name="link" maxlength="2048" placeholder="https://example.com" value="{{ old('link', $offering->link ?? '') }}">@error('link')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $offering ?? null, 'photoRoute' => 'admin.offerings.photos.show'])</div>
        <div class="admin-form-full"><x-admin.form-field name="youtube_video_url" label="YouTube video link (optional)" type="url" :value="$offering->youtube_video_url ?? null" maxlength="2048" placeholder="https://www.youtube.com/watch?v=..." /></div>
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
