@extends('admin.layout')
@section('title', isset($airport) ? 'Edit airport' : 'Add airport')
@section('section-key', 'airports')
@section('section-title', 'Airport Master')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($airport) ? 'Edit airport' : 'Add airport' }}</h1><p class="muted">Enter one airport name.</p></div><a href="{{ route('admin.airports.index') }}">Back to airports</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($airport) ? route('admin.airports.update', $airport) : route('admin.airports.store') }}">
    @csrf
    @if (isset($airport)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Airport name" :value="$airport->name ?? null" maxlength="150" required />
    <div class="actions"><button class="button" type="submit">{{ isset($airport) ? 'Save changes' : 'Add airport' }}</button><a class="button secondary" href="{{ route('admin.airports.index') }}">Cancel</a></div>
</form></div>
@endsection
