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
    <div class="admin-form-field"><label for="villager-address">Address</label><textarea id="villager-address" name="address" rows="3" minlength="10" maxlength="300" required aria-invalid="{{ $errors->has('address') ? 'true' : 'false' }}">{{ old('address', $registration->address) }}</textarea>@error('address')<p role="alert">{{ $message }}</p>@enderror</div>
    <div class="admin-form-field"><label for="villager-village">Village</label>
        <select id="villager-village" name="village_id" required aria-invalid="{{ $errors->has('village_id') ? 'true' : 'false' }}">
            @foreach ($villages->groupBy('state') as $state => $stateVillages)
            <optgroup label="{{ $state }}">@foreach ($stateVillages as $village)<option value="{{ $village->id }}" @selected((int) old('village_id', $registration->village_id) === $village->id)>{{ $village->name }}, {{ $village->district }}{{ $village->status === 'active' ? '' : ' (Inactive)' }}</option>@endforeach</optgroup>
            @endforeach
        </select>
        @error('village_id')<p role="alert">{{ $message }}</p>@enderror
    </div>
    <div class="actions"><button class="button" type="submit">Save changes</button><a class="button secondary" href="{{ route('admin.villagers.show', $registration) }}">Cancel</a></div>
</form>
</div>
@endsection
