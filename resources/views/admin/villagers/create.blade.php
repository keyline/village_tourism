@extends('admin.layout')
@section('title', 'Add enterprise')
@section('section-key', 'villagers')
@section('section-title', 'Enterprises')
@section('content')
<x-admin.page-heading :back-url="route('admin.villagers.index')" back-label="Back to enterprises">
    <h1>Add enterprise</h1><p class="muted">Add contact details. New registrations require review.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact">
<form class="form admin-form--compact" method="post" action="{{ route('admin.villagers.store') }}">
    @csrf
    <div class="admin-form-grid">
    <x-admin.form-field name="first_name" label="First name" maxlength="40" autocomplete="given-name" required />
    <x-admin.form-field name="last_name" label="Last name (optional)" maxlength="40" autocomplete="family-name" />
    <x-admin.form-field name="phone" label="Mobile number" type="tel" inputmode="numeric" autocomplete="tel-national" maxlength="10" pattern="[6-9][0-9]{9}" title="Enter a 10-digit Indian mobile number" required />
    <x-admin.form-field name="email" label="Email (optional)" type="email" autocomplete="email" maxlength="255" />
    <div class="admin-form-field"><label for="villager-state">State (optional)</label><select id="villager-state" name="state_id"><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) old('state_id') === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field"><label for="villager-district">District (optional)</label><select id="villager-district" name="district_id"><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) old('district_id') === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field admin-form-full"><label for="villager-village">Village / location (optional)</label><select id="villager-village" name="village_id"><option value="">Select village</option>@foreach ($villages as $village)<option value="{{ $village->id }}" data-district-id="{{ $village->district_id }}" @selected((string) old('village_id') === (string) $village->id)>{{ $village->name }}</option>@endforeach</select>@error('village_id')<p role="alert">{{ $message }}</p>@enderror</div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.villagers.index') }}">Cancel</a><button class="button" type="submit">Add enterprise</button></div>
</form>
</div>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const state = document.getElementById('villager-state');
    const district = document.getElementById('villager-district');
    const village = document.getElementById('villager-village');
    const updateVillages = () => {
        [...village.options].forEach(option => { if (option.value) option.hidden = option.dataset.districtId !== district.value; });
        if (village.selectedOptions[0]?.hidden) village.value = '';
        village.disabled = !district.value;
    };
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        updateVillages();
    };
    state.addEventListener('change', updateDistricts);
    district.addEventListener('change', updateVillages);
    updateDistricts();
});
</script>
@endsection
