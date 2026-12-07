@extends('admin.layout')
@section('title', 'Offering details')
@section('section-key', 'offerings')
@section('section-title', 'Offerings')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.offerings.index')" back-label="Back to offerings">
    <h1>{{ $offering->name }}</h1><p class="muted">Review offering details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details">
    <div class="actions">
        @if ($offering->status !== 'deactivated')<a class="button secondary" href="{{ route('admin.offerings.edit', $offering) }}">Edit</a>@endif
        @if (in_array($offering->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.offerings.approve', $offering)" title="Approve offering?" :message="'Approve '.$offering->name.'? It can be deapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $offering->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($offering->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.offerings.deapprove', $offering)" title="Deapprove offering?" :message="'Deapprove '.$offering->name.'? It will leave the approved state.'" confirm-label="Deapprove"><input type="hidden" name="version" value="{{ $offering->version }}"><x-slot:trigger><button class="button secondary" type="button">Deapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($offering->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.offerings.deactivate', $offering)" title="Deactivate offering?" :message="'Deactivate '.$offering->name.'? It will no longer be editable from this page.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $offering->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <div><dt>Listing category</dt><dd>{{ $offering->category->name }}</dd></div>
        <div><dt>Offering types</dt><dd>{{ $offering->offeringTypes->pluck('name')->join(', ') }}</dd></div>
        <div class="registration-details-full"><dt>Description</dt><dd>{{ $offering->description }}</dd></div>
        <div><dt>State</dt><dd>{{ $offering->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $offering->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Villages</dt><dd>{{ $offering->villages->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Villagers</dt><dd>{{ $offering->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Location details</dt><dd>{{ $offering->location_text }}</dd></div>
        <div class="registration-details-full"><dt>Link</dt><dd>@if ($offering->link)<a href="{{ $offering->link }}" target="_blank" rel="noopener noreferrer">{{ $offering->link }}</a>@else — @endif</dd></div>
        <div><dt>Status</dt><dd>{{ ucfirst($offering->status) }}</dd></div>
        @if ($offering->youtube_video_url)<div><dt>YouTube video</dt><dd><a href="{{ $offering->youtube_video_url }}" target="_blank" rel="noopener noreferrer">Watch on YouTube</a></dd></div>@endif
        <div><dt>Version</dt><dd>{{ $offering->version }}</dd></div>
        @if ($offering->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $offering->reviewed_at->format('d M Y, H:i') }} by {{ $offering->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ $review->created_at }}</dd></div>@endforeach</dl></div>
@endif
@endsection
