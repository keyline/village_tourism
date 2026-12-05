@extends('admin.layout')
@section('title', isset($headquarter) ? 'Edit HQ' : 'Add HQ')
@section('section-key', 'headquarters')
@section('section-title', 'HQ Master')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($headquarter) ? 'Edit HQ' : 'Add HQ' }}</h1><p class="muted">Enter one headquarters name.</p></div><a href="{{ route('admin.headquarters.index') }}">Back to HQ Master</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($headquarter) ? route('admin.headquarters.update', $headquarter) : route('admin.headquarters.store') }}">
    @csrf
    @if (isset($headquarter)) @method('PUT') @endif
    <x-admin.form-field name="name" label="HQ name" :value="$headquarter->name ?? null" maxlength="150" required />
    <div class="actions"><button class="button" type="submit">{{ isset($headquarter) ? 'Save changes' : 'Add HQ' }}</button><a class="button secondary" href="{{ route('admin.headquarters.index') }}">Cancel</a></div>
</form></div>
@endsection
