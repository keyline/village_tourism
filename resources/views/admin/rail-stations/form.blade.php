@extends('admin.layout')
@section('title', isset($station) ? 'Edit rail station' : 'Add rail station')
@section('section-key', 'rail-stations')
@section('section-title', 'Rail Station Master')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($station) ? 'Edit rail station' : 'Add rail station' }}</h1><p class="muted">Enter one rail station name.</p></div><a href="{{ route('admin.rail-stations.index') }}">Back to rail stations</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($station) ? route('admin.rail-stations.update', $station) : route('admin.rail-stations.store') }}">
    @csrf
    @if (isset($station)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Rail station name" :value="$station->name ?? null" maxlength="150" required />
    <div class="actions"><button class="button" type="submit">{{ isset($station) ? 'Save changes' : 'Add rail station' }}</button><a class="button secondary" href="{{ route('admin.rail-stations.index') }}">Cancel</a></div>
</form></div>
@endsection
