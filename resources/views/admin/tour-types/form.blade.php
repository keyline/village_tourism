@extends('admin.layout')
@section('title', isset($type) ? 'Edit tour type' : 'Add tour type')
@section('section-key', 'tour-types')
@section('section-title', 'Tour Type Master')
@section('content')
<x-admin.page-heading :back-url="route('admin.tour-types.index')" back-label="Back to types">
    <h1>{{ isset($type) ? 'Edit tour type' : 'Add tour type' }}</h1><p class="muted">Enter one tour type name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($type) ? route('admin.tour-types.update', $type) : route('admin.tour-types.store') }}">
    @csrf
    @if (isset($type)) @method('PUT') <x-admin.master-version :record="$type" /> @endif
    <x-admin.form-field name="name" label="Type name" :value="$type->name ?? null" maxlength="100" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.tour-types.index') }}">Cancel</a><button class="button" type="submit">{{ isset($type) ? 'Save changes' : 'Add type' }}</button></div>
</form></div>
@endsection
