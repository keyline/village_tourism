@extends('admin.layout')
@section('title', isset($community) ? 'Edit community' : 'Add community')
@section('section-key', 'communities')
@section('section-title', 'Community')
@section('content')
<x-admin.page-heading :back-url="route('admin.communities.index')" back-label="Back to communities">
    <h1>{{ isset($community) ? 'Edit community' : 'Add community' }}</h1><p class="muted">Enter one community name.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact"><form class="form admin-form--compact" method="post" action="{{ isset($community) ? route('admin.communities.update', $community) : route('admin.communities.store') }}">
    @csrf
    @if (isset($community)) @method('PUT') <x-admin.master-version :record="$community" /> @endif
    <x-admin.form-field name="name" label="Community name" :value="$community->name ?? null" maxlength="150" required />
    <div class="actions admin-form-actions"><a class="button secondary" href="{{ route('admin.communities.index') }}">Cancel</a><button class="button" type="submit">{{ isset($community) ? 'Save changes' : 'Add community' }}</button></div>
</form></div>
@endsection

