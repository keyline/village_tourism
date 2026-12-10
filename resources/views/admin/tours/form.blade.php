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
    @if (isset($tour) && $tour->status === 'deactivated')<p class="muted">Saving changes keeps this listing deactivated until you reactivate it.</p>@endif
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" enctype="multipart/form-data" action="{{ isset($tour) ? route('admin.tours.update', $tour) : route('admin.tours.store') }}">
    @csrf
    @if ($errors->any())<div class="admin-form-errors" role="alert"><strong>Changes were not saved.</strong> Please correct the highlighted fields below. @error('category_id')<p>{{ $message }}</p>@enderror</div>@endif
    @if (isset($tour)) @method('PUT')<input type="hidden" name="version" value="{{ $tour->version }}"> @endif
    <div class="admin-form-grid">
        <div class="admin-form-full"><x-admin.form-field name="name" label="Tour name" :value="$tour->name ?? null" maxlength="150" required /></div>
        <div class="admin-form-field admin-form-full"><label for="tour-short-description">Short description</label><textarea id="tour-short-description" name="short_description" rows="2" maxlength="500" required>{{ old('short_description', $tour->short_description ?? '') }}</textarea>@error('short_description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="tour-description">Description</label><textarea id="tour-description" name="description" rows="4" maxlength="10000" required>{{ old('description', $tour->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-state">State</label><select id="tour-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) $selectedState === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="tour-district">District</label><select id="tour-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) $selectedDistrict === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.multi-select name="village_ids" label="Locations / villages" :options="$villages" :selected="old('village_ids', isset($tour) ? $tour->villages->modelKeys() : [])" placeholder="Select villages" district-select-id="tour-district" :include-coordinates="true" /></div>
        <div class="admin-form-full"><x-admin.multi-select name="villager_ids" label="Villagers (optional)" :options="$villagers" :selected="old('villager_ids', isset($tour) ? $tour->villagers->modelKeys() : [])" placeholder="Select villagers" village-select-name="village_ids" /></div>
        @if (isset($tour) && $tour->source_location)<small class="muted admin-form-full">Excel source location: {{ $tour->source_location }}</small>@endif
        <x-admin.multi-select name="community_ids" label="Communities" :options="$communities" :selected="old('community_ids', isset($tour) ? $tour->communities->modelKeys() : [])" placeholder="Select communities" create-name="new_community_name" :create-value="old('new_community_name')" :create-maxlength="150" />
        <x-admin.multi-select name="types" label="Type" :options="$types" :selected="old('types', $tour->types ?? [])" placeholder="Select tour types" create-name="new_tour_type_name" :create-value="old('new_tour_type_name')" :create-maxlength="100" />
        <div class="admin-form-field admin-form-full" aria-live="polite">
            <span>Village coordinates</span>
            <div>Latitudes: <span id="tour-village-latitudes">Not selected</span></div>
            <div>Longitudes: <span id="tour-village-longitudes">Not selected</span></div>
            <small>Values follow the order of the selected villages in Village Master.</small>
        </div>        <div class="admin-form-full">@include('admin.partials.content-photos-form', ['record' => $tour ?? null, 'photoRoute' => 'admin.tours.photos.show'])</div>
        <div class="admin-form-full">@include('admin.partials.content-videos-form', ['record' => $tour ?? null])</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.tours.index') }}">Cancel</a><button class="button" type="submit">{{ isset($tour) ? 'Save changes' : 'Add tour' }}</button></div>
</form></div>
<script>
(() => {
    const state = document.getElementById('tour-state');
    const district = document.getElementById('tour-district');
    const villageSelect = document.querySelector('[data-multi-select] input[name="village_ids[]"]')?.closest('[data-multi-select]');
    const latitudes = document.getElementById('tour-village-latitudes');
    const longitudes = document.getElementById('tour-village-longitudes');
    const updateCoordinates = () => {
        const selected = [...villageSelect.querySelectorAll('input[name="village_ids[]"]:checked')].map(input => input.closest('[data-option]'));
        latitudes.textContent = selected.map(option => option.dataset.latitude || 'Not set').join(', ') || 'Not selected';
        longitudes.textContent = selected.map(option => option.dataset.longitude || 'Not set').join(', ') || 'Not selected';
    };
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    state.addEventListener('change', updateDistricts);
    district.addEventListener('change', () => queueMicrotask(updateCoordinates));
    villageSelect.addEventListener('change', () => queueMicrotask(updateCoordinates));
    new MutationObserver(updateCoordinates).observe(villageSelect.querySelector('[data-selected-tags]'), { childList: true });
    updateDistricts();
    queueMicrotask(updateCoordinates);
})();
</script>
@endsection
