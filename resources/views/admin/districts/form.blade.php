@extends('admin.layout')
@section('title', isset($district) ? 'Edit district' : 'Add district')
@section('section-key', 'districts')
@section('section-title', 'District')
@section('content')
@php
    $selectedAirports = old('airport_ids', isset($district) ? $district->airports->modelKeys() : []);
    $selectedStations = old('rail_station_ids', isset($district) ? $district->railStations->modelKeys() : []);
    $selectedHeadquarters = old('headquarter_ids', isset($district) ? $district->headquarters->modelKeys() : []);
    $selectedPins = old('pins', isset($district) ? $district->pins->pluck('pin')->all() : []);
@endphp
<x-admin.page-heading :back-url="route('admin.districts.index')" back-label="Back to districts">
    <h1>{{ isset($district) ? 'Edit district' : 'Add district' }}</h1><p class="muted">Choose multiple transport links and add each PIN as a tag.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($district) ? route('admin.districts.update', $district) : route('admin.districts.store') }}">
    @csrf
    @if (isset($district)) @method('PUT') <x-admin.master-version :record="$district" /> @endif
    <div class="admin-form-grid">
        <div class="admin-form-field"><label for="district-state">State *</label><select id="district-state" name="state_id" required aria-invalid="{{ $errors->has('state_id') ? 'true' : 'false' }}"><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) old('state_id', $district->state_id ?? '') === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <x-admin.form-field name="name" label="District name *" :value="$district->name ?? null" maxlength="150" required />
        <x-admin.multi-select name="airport_ids" label="By air" :options="$airports" :selected="$selectedAirports" placeholder="Select airports" />
        <x-admin.multi-select name="rail_station_ids" label="By rail" :options="$railStations" :selected="$selectedStations" placeholder="Select rail stations" />
        <div class="admin-form-field"><label for="district-road">By road</label><textarea id="district-road" name="by_road" rows="4" maxlength="5000">{{ old('by_road', $district->by_road ?? '') }}</textarea>@error('by_road')<p role="alert">{{ $message }}</p>@enderror</div>
        <x-admin.multi-select name="headquarter_ids" label="Nearest HQ" :options="$headquarters" :selected="$selectedHeadquarters" placeholder="Select headquarters" state-select-id="district-state" />
        {{--
        <div class="admin-form-field admin-form-full"><label for="district-short-description">Short description</label><textarea id="district-short-description" name="short_description" rows="2" maxlength="500">{{ old('short_description', $district->short_description ?? '') }}</textarea>@error('short_description')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field admin-form-full"><label for="district-description">Description</label><textarea id="district-description" name="description" rows="4" maxlength="10000">{{ old('description', $district->description ?? '') }}</textarea>@error('description')<p role="alert">{{ $message }}</p>@enderror</div>
        --}}
        <div class="admin-form-field"><label for="district-pin-input">PIN codes</label><div id="district-pin-tags" class="district-pin-tags">@foreach ($selectedPins as $pin)<span class="district-pin-tag"><span>{{ $pin }}</span><input type="hidden" name="pins[]" value="{{ $pin }}"><button type="button" aria-label="Remove PIN {{ $pin }}">&times;</button></span>@endforeach</div><div class="district-pin-entry"><input id="district-pin-input" type="text" inputmode="numeric" pattern="[1-9][0-9]{5}" maxlength="6" placeholder="Enter 6-digit PIN"><button class="button secondary" id="district-pin-add" type="button">Add PIN</button></div><small>Add each six-digit PIN separately.</small>@error('pins')<p role="alert">{{ $message }}</p>@enderror @error('pins.*')<p role="alert">{{ $message }}</p>@enderror</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.districts.index') }}">Cancel</a><button class="button" type="submit">{{ isset($district) ? 'Save changes' : 'Add district' }}</button></div>
</form></div>
<script>
(() => {
    const input = document.getElementById('district-pin-input');
    const tags = document.getElementById('district-pin-tags');
    const add = () => {
        const pin = input.value.trim();
        if (!/^[1-9][0-9]{5}$/.test(pin)) { input.setCustomValidity('Enter a valid six-digit PIN.'); input.reportValidity(); return; }
        if ([...tags.querySelectorAll('input[name="pins[]"]')].some(field => field.value === pin)) { input.setCustomValidity('This PIN has already been added.'); input.reportValidity(); return; }
        const tag = document.createElement('span');
        tag.className = 'district-pin-tag';
        const label = document.createElement('span');
        label.textContent = pin;
        const hidden = document.createElement('input');
        hidden.type = 'hidden'; hidden.name = 'pins[]'; hidden.value = pin;
        const remove = document.createElement('button');
        remove.type = 'button'; remove.setAttribute('aria-label', 'Remove PIN ' + pin); remove.textContent = '×';
        tag.append(label, hidden, remove); tags.append(tag); input.value = ''; input.setCustomValidity(''); input.focus();
    };
    document.getElementById('district-pin-add').addEventListener('click', add);
    input.addEventListener('input', () => input.setCustomValidity(''));
    input.addEventListener('keydown', event => { if (event.key === 'Enter' || event.key === ',') { event.preventDefault(); add(); } });
    tags.addEventListener('click', event => { if (event.target.closest('button')) event.target.closest('.district-pin-tag').remove(); });
    input.form.addEventListener('submit', event => { if (input.value.trim()) { event.preventDefault(); add(); if (!input.value.trim()) input.form.requestSubmit(); } });
})();
</script>
@endsection
