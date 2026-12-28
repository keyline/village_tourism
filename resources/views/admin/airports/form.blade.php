@extends('admin.layout')
@section('title', isset($airport) ? 'Edit airport' : 'Add airport')
@section('section-key', 'airports')
@section('section-title', 'Airport')
@section('content')
<x-admin.page-heading :back-url="route('admin.airports.index')" back-label="Back to airports">
    <h1>{{ isset($airport) ? 'Edit airport' : 'Add airport' }}</h1><p class="muted">Enter one airport name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($airport) ? route('admin.airports.update', $airport) : route('admin.airports.store') }}">
    @csrf
    @if (isset($airport)) @method('PUT') <x-admin.master-version :record="$airport" /> @endif
    <x-admin.form-field name="name" label="Airport name" :value="$airport->name ?? null" maxlength="150" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.airports.index') }}">Cancel</a><button class="button" type="submit">{{ isset($airport) ? 'Save changes' : 'Add airport' }}</button></div>
</form></div>
@endsection
