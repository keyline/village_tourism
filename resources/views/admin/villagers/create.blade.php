@extends('admin.layout')
@section('title', 'Add villager')
@section('section-key', 'villagers')
@section('section-title', 'Villagers')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>Add villager</h1><p class="muted">Enter the guide details and choose every village they serve. New registrations require review.</p></div><a href="{{ route('admin.villagers.index') }}">Back to villagers</a></div>
<div class="admin-card admin-card--form">
<form class="form" method="post" action="{{ route('admin.villagers.store') }}">
    @csrf
    <x-admin.form-field name="first_name" label="First name" maxlength="40" required />
    <x-admin.form-field name="last_name" label="Last name" maxlength="40" />
    <x-admin.form-field name="phone" label="Phone" maxlength="10" required />
    <div class="admin-form-field"><label for="villager-type">Villager type</label>
        <select id="villager-type" name="villager_type" required aria-invalid="{{ $errors->has('villager_type') ? 'true' : 'false' }}">
            <option value="">Select type</option>
            @foreach (\App\Models\VillagerProfile::VILLAGER_TYPES as $type)<option value="{{ $type }}" @selected(old('villager_type') === $type)>{{ $type }}</option>@endforeach
        </select>
        @error('villager_type')<p role="alert">{{ $message }}</p>@enderror
    </div>
    <div class="admin-form-field" id="guide-type-field" hidden style="display:none"><label for="guide-type">Guide Type</label>
        <select id="guide-type" name="guide_type" aria-invalid="{{ $errors->has('guide_type') ? 'true' : 'false' }}"><option value="">Select guide type</option>
            @foreach ($guideTypes as $guideType)<option value="{{ $guideType }}" @selected(old('guide_type') === $guideType)>{{ $guideType }}</option>@endforeach
        </select>
        @error('guide_type')<p role="alert">{{ $message }}</p>@enderror
    </div>
    <div class="admin-form-field" id="other-type-field" hidden style="display:none"><label for="other-type">Type</label><input id="other-type" name="other_type" value="{{ old('other_type') }}" maxlength="100" aria-invalid="{{ $errors->has('other_type') ? 'true' : 'false' }}">@error('other_type')<p role="alert">{{ $message }}</p>@enderror</div>
    <x-admin.multi-select name="village_ids" label="Villages / locations" :options="$villages" :selected="old('village_ids', [])" placeholder="Select villages" />
    <div class="actions"><button class="button" type="submit">Add villager</button><a class="button secondary" href="{{ route('admin.villagers.index') }}">Cancel</a></div>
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
