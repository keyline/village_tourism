@extends('admin.layout')
@section('title', 'Event details')
@section('section-key', 'events')
@section('section-title', 'Events')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.events.index')" back-label="Back to events">
    <h1>{{ $event->name }}</h1><p class="muted">Review event details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details">
    <div class="actions">
        @if ($event->status !== 'deactivated')<a class="button secondary" href="{{ route('admin.events.edit', $event) }}">Edit</a>@endif
        @if (in_array($event->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.events.approve', $event)" title="Approve event?" :message="'Approve '.$event->name.'? It can be deapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $event->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($event->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.events.deapprove', $event)" title="Deapprove event?" :message="'Deapprove '.$event->name.'? It will leave the approved state.'" confirm-label="Deapprove"><input type="hidden" name="version" value="{{ $event->version }}"><x-slot:trigger><button class="button secondary" type="button">Deapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($event->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.events.deactivate', $event)" title="Deactivate event?" :message="'Deactivate '.$event->name.'? It will no longer be editable from this page.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $event->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <div><dt>Listing category</dt><dd>{{ $event->category->name }}</dd></div>
        <div><dt>Description</dt><dd>{{ $event->description }}</dd></div>
        <div><dt>State</dt><dd>{{ $event->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $event->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Locations</dt><dd>{{ $event->villages->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Villagers</dt><dd>{{ $event->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Type</dt><dd>{{ implode(', ', $event->types) }}</dd></div>
        <div><dt>Time range</dt><dd>{{ $event->timeLabel() }}</dd></div>
        <div><dt>Contact number</dt><dd>{{ $event->contact_number ?: '—' }}</dd></div>
        <div><dt>Email ID</dt><dd>{{ $event->email ?: '—' }}</dd></div>
        <div><dt>Website</dt><dd>@if ($event->website)<a href="{{ $event->website }}" target="_blank" rel="noopener noreferrer">{{ $event->website }}</a>@else — @endif</dd></div>
        <div><dt>Status</dt><dd>{{ ucfirst($event->status) }}</dd></div>
        @if ($event->youtube_video_url)<div><dt>YouTube video</dt><dd><a href="{{ $event->youtube_video_url }}" target="_blank" rel="noopener noreferrer">Watch on YouTube</a></dd></div>@endif
        <div><dt>Version</dt><dd>{{ $event->version }}</dd></div>
        @if ($event->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $event->reviewed_at->format('d M Y, H:i') }} by {{ $event->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ $review->created_at }}</dd></div>@endforeach</dl></div>
@endif
@endsection
