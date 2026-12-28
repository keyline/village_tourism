@extends('admin.layout')
@section('title', isset($taluka) ? 'Edit Taluka' : 'Add Taluka')
@section('section-key', 'talukas')
@section('section-title', 'Taluka')
@section('content')
<x-admin.page-heading :back-url="route('admin.talukas.index')" back-label="Back to Talukas">
    <h1>{{ isset($taluka) ? 'Edit Taluka' : 'Add Taluka' }}</h1><p class="muted">Select the state and district for this Taluka.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($taluka) ? route('admin.talukas.update', $taluka) : route('admin.talukas.store') }}">
    @csrf
    @if (isset($taluka)) @method('PUT') <x-admin.master-version :record="$taluka" /> @endif
    <div class="admin-form-grid">
        <div class="admin-form-field"><label for="taluka-state">State</label><select id="taluka-state" name="state_id" required aria-invalid="{{ $errors->has('state_id') ? 'true' : 'false' }}"><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) old('state_id', $taluka->state_id ?? '') === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-field"><label for="taluka-district">District</label><select id="taluka-district" name="district_id" required aria-invalid="{{ $errors->has('district_id') ? 'true' : 'false' }}"><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) old('district_id', $taluka->district_id ?? '') === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
        <div class="admin-form-full"><x-admin.form-field name="name" label="Taluka name" :value="$taluka->name ?? null" maxlength="150" required /></div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.talukas.index') }}">Cancel</a><button class="button" type="submit">{{ isset($taluka) ? 'Save changes' : 'Add Taluka' }}</button></div>
</form></div>
<script>
(() => {
    const state = document.getElementById('taluka-state');
    const district = document.getElementById('taluka-district');
    const filterDistricts = () => {
        let selectedStillVisible = false;
        [...district.options].forEach(option => {
            if (!option.value) return;
            option.hidden = option.dataset.stateId !== state.value;
            option.disabled = option.hidden;
            if (option.selected && !option.hidden) selectedStillVisible = true;
        });
        if (!selectedStillVisible) district.value = '';
        district.disabled = !state.value;
    };
    state.addEventListener('change', filterDistricts);
    filterDistricts();
})();
</script>
@endsection
