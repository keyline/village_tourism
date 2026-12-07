@extends('admin.layout')
@section('title', isset($tour) ? 'Edit tour' : 'Add tour')
@section('section-key', 'tours')
@section('section-title', 'Tours')
@section('content')
@php
    $selectedVillage = isset($tour) ? $tour->villages->first() : null;
    $selectedState = old('state_id', $selectedVillage?->state_id ?? '');
    $selectedDistrict = old('district_id', $selectedVillage?->district_id ?? '');
@endphp
<x-admin.page-heading :back-url="isset($tour) ? route('admin.tours.show', $tour) : route('admin.tours.index')" back-label="Back to tours">
    <h1>{{ isset($tour) ? 'Edit tour' : 'Add tour' }}</h1><p class="muted">Enter the tour details from the Tour sheet. Approval is a separate review step.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($tour) ? route('admin.tours.update', $tour) : route('admin.tours.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below.</div>@endif
    @if (isset($tour)) @method('PUT')<input type="hidden" name="version" value="{{ $tour->version }}"> @endif
    <div class="admin-form-grid">
        <x-admin.form-field name="name" label="Tour name" :value="$tour->name ?? null" maxlength="150" required />
        <div class="admin-form-field"><label for="tour-category">Listing category type</label><select id="tour-category" name="category_id" required><option value="">Select category</option>@foreach ($categories as $category)<option value="{{ $category->id }}" @selected((string) old('category_id', $tour->category_id ?? $defaultCategoryId) === (string) $category->id)>{{ $category->name }}</option>@endforeach</select>@error('category_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="tour-short-description">Short description</label><textarea id="tour-short-description" name="short_description" rows="2" maxlength="500" required>{{ old('short_description', $tour->short_description ?? '') }}</textarea>@error('short_description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="tour-description">Description</label><textarea id="tour-description" name="description" rows="4" maxlength="10000" required>{{ old('description', $tour->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-state">State</label><select id="tour-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-district">District</label><select id="tour-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages" :options="$villages" :selected="old('village_ids', isset($tour) ? $tour->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="tour-district" /></div>
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers (optional)" :options="$villagers" :selected="old('villager_ids', isset($tour) ? $tour->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        @if (isset($tour) && $tour->source_location)<small class="muted admin-form-full">Excel source location: {{ $tour->source_location }}</small>@endif
        <x-admin.multi-select name="community_ids" label="Communities" :options="$communities" :selected="old('community_ids', isset($tour) ? $tour->communities->modelKeys() : [])" placeholder="Select communities" />
        <x-admin.multi-select name="types" label="Type" :options="$types" :selected="old('types', $tour->types ?? [])" placeholder="Select tour types" />
        <div class="admin-form-field"><label for="tour-latitude">Latitude</label><input id="tour-latitude" type="number" name="latitude" min="-90" max="90" step="any" value="{{ old('latitude', $tour->latitude ?? '') }}" placeholder="e.g. 19.161232">@error('latitude')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-longitude">Longitude</label><input id="tour-longitude" type="number" name="longitude" min="-180" max="180" step="any" value="{{ old('longitude', $tour->longitude ?? '') }}" placeholder="e.g. 82.343855">@error('longitude')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><a id="tour-map-link" class="button secondary" href="https://www.google.com/maps" target="_blank" rel="noopener noreferrer">Find in Google Maps ↗</a><small class="muted">Check the pin and copy its coordinates. Automatic lookup can be connected when a Google Maps API key is provided.</small></div>
        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $tour ?? null, 'photoRoute' => 'admin.tours.photos.show'])</div>
        <div class="admin-form-full"><x-admin.form-field name="youtube_video_url" label="YouTube video link (optional)" type="url" :value="$tour->youtube_video_url ?? null" maxlength="2048" placeholder="https://www.youtube.com/watch?v=..." /></div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.tours.index') }}">Cancel</a><button class="button" type="submit">{{ isset($tour) ? 'Save changes' : 'Add tour' }}</button></div>
</form></div>
<script>
(() => {
    const name = document.getElementById('field-name');
    const state = document.getElementById('tour-state');
    const district = document.getElementById('tour-district');
    const mapLink = document.getElementById('tour-map-link');
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    const updateLink = () => {
        const villages = [...document.querySelectorAll('input[name="village_ids[]"]:checked')].map(input => input.closest('label').querySelector('span').textContent);
        const districtName = district.value ? district.selectedOptions[0]?.textContent : '';
        const stateName = state.value ? state.selectedOptions[0]?.textContent : '';
        const query = [villages.join(', ') || name.value, districtName, stateName, 'India'].filter(Boolean).join(', ');
        mapLink.href = 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(query);
    };
    name.addEventListener('input', updateLink);
    state.addEventListener('change', updateDistricts);
    district.addEventListener('change', () => queueMicrotask(updateLink));
    document.querySelectorAll('input[name="village_ids[]"]').forEach(input => input.addEventListener('change', updateLink));
    updateDistricts();
    updateLink();
})();
</script>
@endsection
