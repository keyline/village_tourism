@extends('admin.layout')
@section('title', isset($type) ? 'Edit offering type' : 'Add offering type')
@section('section-key', 'offering-types')
@section('section-title', 'Offerings Type Master')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($type) ? 'Edit offering type' : 'Add offering type' }}</h1><p class="muted">Enter one offering type name.</p></div><a href="{{ route('admin.offering-types.index') }}">Back to types</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($type) ? route('admin.offering-types.update', $type) : route('admin.offering-types.store') }}">
    @csrf
    @if (isset($type)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Type name" :value="$type->name ?? null" maxlength="100" required />
    <div class="actions"><button class="button" type="submit">{{ isset($type) ? 'Save changes' : 'Add type' }}</button><a class="button secondary" href="{{ route('admin.offering-types.index') }}">Cancel</a></div>
</form></div>
@endsection
