@extends('admin.layout')
@section('title', isset($station) ? 'Edit rail station' : 'Add rail station')
@section('section-key', 'rail-stations')
@section('section-title', 'Rail Station')
@section('content')
<x-admin.page-heading :back-url="route('admin.rail-stations.index')" back-label="Back to rail stations">
    <h1>{{ isset($station) ? 'Edit rail station' : 'Add rail station' }}</h1><p class="muted">Enter one rail station name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($station) ? route('admin.rail-stations.update', $station) : route('admin.rail-stations.store') }}">
    @csrf
    @if (isset($station)) @method('PUT') <x-admin.master-version :record="$station" /> @endif
    <x-admin.form-field name="name" label="Rail station name" :value="$station->name ?? null" maxlength="150" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.rail-stations.index') }}">Cancel</a><button class="button" type="submit">{{ isset($station) ? 'Save changes' : 'Add rail station' }}</button></div>
</form></div>
@endsection
