@extends('admin.layout')
@section('title', isset($type) ? 'Edit offering type' : 'Add offering type')
@section('section-key', 'offering-types')
@section('section-title', 'Offerings Type Master')
@section('content')
<x-admin.page-heading :back-url="route('admin.offering-types.index')" back-label="Back to types">
    <h1>{{ isset($type) ? 'Edit offering type' : 'Add offering type' }}</h1><p class="muted">Enter one offering type name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($type) ? route('admin.offering-types.update', $type) : route('admin.offering-types.store') }}">
    @csrf
    @if (isset($type)) @method('PUT') <x-admin.master-version :record="$type" /> @endif
    <x-admin.form-field name="name" label="Type name" :value="$type->name ?? null" maxlength="100" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.offering-types.index') }}">Cancel</a><button class="button" type="submit">{{ isset($type) ? 'Save changes' : 'Add type' }}</button></div>
</form></div>
@endsection
