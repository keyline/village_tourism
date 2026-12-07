@extends('admin.layout')
@section('title', 'Add villager')
@section('section-key', 'villagers')
@section('section-title', 'Villagers')
@section('content')
<x-admin.page-heading :back-url="route('admin.villagers.index')" back-label="Back to villagers">
    <h1>Add villager</h1><p class="muted">Add contact details and the villages they serve. New registrations require review.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact">
<form class="form admin-form--compact" method="post" action="{{ route('admin.villagers.store') }}">
    @csrf
    <div class="admin-form-grid">
    <x-admin.form-field name="first_name" label="First name" maxlength="40" autocomplete="given-name" required />
    <x-admin.form-field name="last_name" label="Last name (optional)" maxlength="40" autocomplete="family-name" />
    <x-admin.form-field name="phone" label="Mobile number" type="tel" inputmode="numeric" autocomplete="tel-national" maxlength="10" pattern="[6-9][0-9]{9}" title="Enter a 10-digit Indian mobile number" required />
    <div class="admin-form-field"><label for="villager-type">Villager type</label>
        <select id="villager-type" name="villager_type" required aria-invalid="{{ $errors->has('villager_type') ? 'true' : 'false' }}">
            <option value="">Select type</option>
            @foreach (\App\Models\VillagerProfile::VILLAGER_TYPES as $type)<option value="{{ $type }}" @selected(old('villager_type') === $type)>{{ $type }}</option>@endforeach
        </select>
        @error('villager_type')<p role="alert">{{ $message }}</p>@enderror
    </div>
    <div class="admin-form-field admin-form-full" id="guide-type-field" hidden style="display:none"><label for="guide-type">Guide Type</label>
        <select id="guide-type" name="guide_type" aria-invalid="{{ $errors->has('guide_type') ? 'true' : 'false' }}"><option value="">Select guide type</option>
            @foreach ($guideTypes as $guideType)<option value="{{ $guideType }}" @selected(old('guide_type') === $guideType)>{{ $guideType }}</option>@endforeach
        </select>
        @error('guide_type')<p role="alert">{{ $message }}</p>@enderror
    </div>
    <div class="admin-form-field admin-form-full" id="other-type-field" hidden style="display:none"><label for="other-type">Type</label><input id="other-type" name="other_type" value="{{ old('other_type') }}" maxlength="100" aria-invalid="{{ $errors->has('other_type') ? 'true' : 'false' }}">@error('other_type')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field"><label for="villager-state">State</label><select id="villager-state" name="state_id" required><option value="">Select state</option>@foreach ($states as $state)<option value="{{ $state->id }}" @selected((string) old('state_id') === (string) $state->id)>{{ $state->name }}</option>@endforeach</select>@error('state_id')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field"><label for="villager-district">District</label><select id="villager-district" name="district_id" required><option value="">Select district</option>@foreach ($districts as $district)<option value="{{ $district->id }}" data-state-id="{{ $district->state_id }}" @selected((string) old('district_id') === (string) $district->id)>{{ $district->name }}</option>@endforeach</select>@error('district_id')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-full">
    <x-admin.multi-select name="village_ids" label="Locations / villages" :options="$villages" :selected="old('village_ids', [])" placeholder="Select villages" district-select-id="villager-district" />
    </div>
    </div>
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.villagers.index') }}">Cancel</a><button class="button" type="submit">Add villager</button></div>
</form>
</div>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const type = document.getElementById('villager-type');
    const guideField = document.getElementById('guide-type-field');
    const otherField = document.getElementById('other-type-field');
    const guide = document.getElementById('guide-type');
    const other = document.getElementById('other-type');
    const state = document.getElementById('villager-state');
    const district = document.getElementById('villager-district');
    const updateDistricts = () => {
        [...district.options].forEach(option => { if (option.value) option.hidden = option.dataset.stateId !== state.value; });
        if (district.selectedOptions[0]?.hidden) district.value = '';
        district.disabled = !state.value;
        district.dispatchEvent(new Event('change'));
    };
    const updateType = () => {
        guideField.hidden = type.value !== 'Guide Tour Agency';
        otherField.hidden = type.value !== 'Others';
        guideField.style.display = guideField.hidden ? 'none' : '';
        otherField.style.display = otherField.hidden ? 'none' : '';
        guide.required = !guideField.hidden;
        other.required = !otherField.hidden;
        guide.disabled = guideField.hidden;
        other.disabled = otherField.hidden;
    };
    type.addEventListener('change', updateType);
    state.addEventListener('change', updateDistricts);
    updateType();
    updateDistricts();
});
</script>
@endsection
