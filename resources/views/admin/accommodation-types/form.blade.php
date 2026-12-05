@extends('admin.layout')
@section('title', isset($type) ? 'Edit accommodation type' : 'Add accommodation type')
@section('section-key', 'accommodation-types')
@section('section-title', 'Accommodation Type Master')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($type) ? 'Edit accommodation type' : 'Add accommodation type' }}</h1><p class="muted">Enter one accommodation type name.</p></div><a href="{{ route('admin.accommodation-types.index') }}">Back to types</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($type) ? route('admin.accommodation-types.update', $type) : route('admin.accommodation-types.store') }}">
    @csrf
    @if (isset($type)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Type name" :value="$type->name ?? null" maxlength="100" required />
    <div class="actions"><button class="button" type="submit">{{ isset($type) ? 'Save changes' : 'Add type' }}</button><a class="button secondary" href="{{ route('admin.accommodation-types.index') }}">Cancel</a></div>
</form></div>
@endsection
