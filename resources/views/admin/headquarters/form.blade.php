@extends('admin.layout')
@section('title', isset($headquarter) ? 'Edit HQ' : 'Add HQ')
@section('section-key', 'headquarters')
@section('section-title', 'HQ Master')
@section('content')
<x-admin.page-heading :back-url="route('admin.headquarters.index')" back-label="Back to HQ Master">
    <h1>{{ isset($headquarter) ? 'Edit HQ' : 'Add HQ' }}</h1><p class="muted">Enter one headquarters name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($headquarter) ? route('admin.headquarters.update', $headquarter) : route('admin.headquarters.store') }}">
    @csrf
    @if (isset($headquarter)) @method('PUT') @endif
    <x-admin.form-field name="name" label="HQ name" :value="$headquarter->name ?? null" maxlength="150" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.headquarters.index') }}">Cancel</a><button class="button" type="submit">{{ isset($headquarter) ? 'Save changes' : 'Add HQ' }}</button></div>
</form></div>
@endsection
