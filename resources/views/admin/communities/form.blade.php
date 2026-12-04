@extends('admin.layout')
@section('title', isset($community) ? 'Edit community' : 'Add community')
@section('section-key', 'communities')
@section('section-title', 'Community Master')
@section('content')
<div class="admin-heading admin-heading--form"><div><h1>{{ isset($community) ? 'Edit community' : 'Add community' }}</h1><p class="muted">Enter one community name.</p></div><a href="{{ route('admin.communities.index') }}">Back to communities</a></div>
<div class="admin-card admin-card--form"><form class="form" method="post" action="{{ isset($community) ? route('admin.communities.update', $community) : route('admin.communities.store') }}">
    @csrf
    @if (isset($community)) @method('PUT') @endif
    <x-admin.form-field name="name" label="Community name" :value="$community->name ?? null" maxlength="150" required />
    <div class="actions"><button class="button" type="submit">{{ isset($community) ? 'Save changes' : 'Add community' }}</button><a class="button secondary" href="{{ route('admin.communities.index') }}">Cancel</a></div>
</form></div>
@endsection

