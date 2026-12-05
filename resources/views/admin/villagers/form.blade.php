@extends('admin.layout')
@section('title', 'Edit villager')
@section('section-key', 'villagers')
@section('section-title', 'Villagers')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>Edit villager</h1><p class="muted">Update profile details. The approval status stays unchanged.</p></div><a href="{{ route('admin.villagers.show', $registration) }}">Back to profile</a></div>
<div class="admin-card admin-card--form">
<form class="form" method="post" action="{{ route('admin.villagers.update', $registration) }}">
    @csrf
    @method('PUT')
    <input type="hidden" name="submission_version" value="{{ $registration->submission_version }}">
    <x-admin.form-field name="name" label="Full name" :value="$registration->user->name" maxlength="80" required />
    <div class="admin-form-field"><label for="villager-phone">Verified mobile number</label><input id="villager-phone" value="{{ $registration->phone }}" readonly aria-describedby="villager-phone-help"><small class="muted" id="villager-phone-help">The verified mobile number cannot be changed here.</small></div>
    <div class="admin-form-field"><label for="villager-address">Address</label><textarea id="villager-address" name="address" rows="3" minlength="10" maxlength="300" aria-invalid="{{ $errors->has('address') ? 'true' : 'false' }}">{{ old('address', $registration->address) }}</textarea>@error('address')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field"><label for="villager-type">Villager type</label><select id="villager-type" name="villager_type" required><option value="">Select type</option>@foreach (\App\Models\VillagerProfile::VILLAGER_TYPES as $type)<option value="{{ $type }}" @selected(old('villager_type', $registration->villager_type) === $type)>{{ $type }}</option>@endforeach</select>@error('villager_type')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field" id="guide-type-field" hidden style="display:none"><label for="guide-type">Guide Type</label><select id="guide-type" name="guide_type"><option value="">Select guide type</option>@foreach ($guideTypes as $guideType)<option value="{{ $guideType }}" @selected(old('guide_type', $registration->guide_type) === $guideType)>{{ $guideType }}</option>@endforeach</select>@error('guide_type')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field" id="other-type-field" hidden style="display:none"><label for="other-type">Type</label><input id="other-type" name="other_type" value="{{ old('other_type', $registration->other_type) }}" maxlength="100">@error('other_type')<p role="alert">{{ $message }}</p>@enderror</div>
    <x-admin.multi-select name="village_ids" label="Villages / locations" :options="$villages" :selected="old('village_ids', $registration->villages->pluck('id')->push($registration->village_id)->unique()->all())" placeholder="Select villages" :show-inactive="true" />
    <small class="muted">The current primary village remains primary while selected.</small>
    <div class="actions"><button class="button" type="submit">Save changes</button><a class="button secondary" href="{{ route('admin.villagers.show', $registration) }}">Cancel</a></div>
</form>
</div>
<script>
document.addEventListener('DOMContentLoaded', () => {
    const type = document.getElementById('villager-type');
    const guideField = document.getElementById('guide-type-field');
    const otherField = document.getElementById('other-type-field');
    const guide = document.getElementById('guide-type');
    const other = document.getElementById('other-type');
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
    updateType();
});
</script>
@endsection
