@extends('admin.layout')
@section('title', isset($attraction) ? 'Edit attraction' : 'Add attraction')
@section('section-key', 'attractions')
@section('section-title', 'Attractions')
@section('content')
@php
    $selectedVillage = isset($attraction) ? $attraction->villages->first() : null;
    $selectedState = old('state_id', $selectedVillage?->state_id ?? '');
    $selectedDistrict = old('district_id', $selectedVillage?->district_id ?? '');
@endphp
<x-admin.page-heading :back-url="isset($attraction) ? route('admin.attractions.show', $attraction) : route('admin.attractions.index')" back-label="Back to attractions">
    <h1>{{ isset($attraction) ? 'Edit attraction' : 'Add attraction' }}</h1><p class="muted">Enter the attraction details. Approval is a separate review step.</p>
    @if (isset($attraction) && $attraction->status === 'deactivated')<p class="muted">Saving changes keeps this listing deactivated until you reactivate it.</p>@endif
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($attraction) ? route('admin.attractions.update', $attraction) : route('admin.attractions.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below.</div>@endif
    @if (isset($attraction)) @method('PUT')<input type="hidden" name="version" value="{{ $attraction->version }}"> @endif
    <div class="admin-form-grid">
        <div class="admin-form-full"><x-admin.form-field name="name" label="Attraction name" :value="$attraction->name ?? null" maxlength="150" required /></div>
        <div class="admin-form-field admin-form-full"><label for="attraction-short-description">Short description</label><textarea id="attraction-short-description" name="short_description" rows="2" maxlength="500" required>{{ old('short_description', $attraction->short_description ?? '') }}</textarea>@error('short_description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="attraction-description">Description</label><textarea id="attraction-description" name="description" rows="4" maxlength="10000" required>{{ old('description', $attraction->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="attraction-state">State</label><select id="attraction-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="attraction-district">District</label><select id="attraction-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <x-admin.multi-select name="village_ids" label="Locations / villages" :options="$villages" :selected="old('village_ids', isset($attraction) ? $attraction->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="attraction-district" />
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers (optional)" :options="$villagers" :selected="old('villager_ids', isset($attraction) ? $attraction->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        <x-admin.multi-select name="types" label="Type" :options="$types" :selected="old('types', $attraction->types ?? [])" placeholder="Select attraction types" create-name="new_attraction_type_name" :create-value="old('new_attraction_type_name')" :create-maxlength="100" />
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $attraction ?? null, 'photoRoute' => 'admin.attractions.photos.show'])</div>
        <div class="admin-form-full">@include('admin.partials.content-videos-form', ['record' => $attraction ?? null])</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.attractions.index') }}">Cancel</a><button class="button" type="submit">{{ isset($attraction) ? 'Save changes' : 'Add attraction' }}</button></div>
</form></div>
<script>
(() => {
    const state = document.getElementById('attraction-state');
    const district = document.getElementById('attraction-district');
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    state.addEventListener('change', updateDistricts);
    updateDistricts();
})();
</script>
@endsection
