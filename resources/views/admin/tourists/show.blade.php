@extends('admin.layout')
@section('title', 'Tourist details')
@section('section-key', 'tourists')
@section('section-title', 'Tourists')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.tourists.index')" back-label="Back to tourists">
    <h1>{{ $tourist->user->name ?: 'Traveller' }}</h1><p class="muted">Tourist details and account status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details">
    <div class="actions">
        @if ($tourist->status !== 'deactivated')<a class="button secondary" href="{{ route('admin.tourists.edit', $tourist) }}">Edit</a>@endif
        @if ($tourist->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.tourists.deactivate', $tourist)" title="Deactivate tourist?" :message="'Deactivate '.$tourist->user->name.'? The user account will become inactive.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $tourist->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <div><dt>Email</dt><dd>{{ $tourist->user->email }}</dd></div>
        <div><dt>Phone number</dt><dd>{{ $tourist->phone }}</dd></div>
        <div><dt>Address</dt><dd>{{ $tourist->address }}</dd></div>
        <div><dt>Status</dt><dd>{{ ucfirst($tourist->status) }}</dd></div>
        <div><dt>User account</dt><dd>{{ $tourist->user->is_active ? 'Active' : 'Inactive' }}</dd></div>
        <div><dt>Version</dt><dd>{{ $tourist->version }}</dd></div>
        @if ($tourist->deactivated_at)<div><dt>Deactivated</dt><dd>{{ $tourist->deactivated_at->format('d M Y, H:i') }}</dd></div>@endif
    </dl>
</div>
@endsection
