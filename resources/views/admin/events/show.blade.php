@extends('admin.layout')
@section('title', 'Event details')
@section('section-key', 'events')
@section('section-title', 'Events')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.events.index')" back-label="Back to events">
    <h1>{{ $event->name }}</h1><p class="muted">Review event details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details admin-card--listing">
    <div class="actions">
        @if ($event->status === 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.events.reactivate', $event)" title="Reactivate event?" :message="'Reactivate '.$event->name.'? It will return to the approved state after the approval checks pass.'" confirm-label="Reactivate"><input type="hidden" name="version" value="{{ $event->version }}"><x-slot:trigger><button class="button" type="button">Reactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        <a class="button secondary" href="{{ route('admin.events.edit', $event) }}">Edit</a>
        @if (in_array($event->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.events.approve', $event)" title="Approve event?" :message="'Approve '.$event->name.'? It can be disapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $event->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($event->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.events.deapprove', $event)" title="Disapprove event?" :message="'Disapprove '.$event->name.'? It will leave the approved state.'" confirm-label="Disapprove"><input type="hidden" name="version" value="{{ $event->version }}"><x-slot:trigger><button class="button secondary" type="button">Disapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($event->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.events.deactivate', $event)" title="Deactivate event?" :message="'Deactivate '.$event->name.'? It will be hidden. You can reactivate it later.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $event->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <x-admin.listing-location-details :record="$event" :tour="false" />
        <div class="registration-details-full"><dt>Short description</dt><dd>{{ $event->short_description ?: '?' }}</dd></div>
        <div class="registration-details-full"><dt>Long description</dt><dd><x-admin.listing-description :value="$event->description" /></dd></div>
        <div><dt>State</dt><dd>{{ $event->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $event->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Locations</dt><dd>{{ $event->villages->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Enterprises</dt><dd>{{ $event->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Type</dt><dd>{{ implode(', ', $event->types) }}</dd></div>
        <div><dt>Time range</dt><dd>{{ $event->timeLabel() }}</dd></div>
        <div><dt>Contact number</dt><dd>{{ $event->contact_number ?: '—' }}</dd></div>
        <div><dt>Email ID</dt><dd>{{ $event->email ?: '—' }}</dd></div>
        <div><dt>Website</dt><dd>@if ($event->website)<a href="{{ $event->website }}" target="_blank" rel="noopener noreferrer">{{ $event->website }}</a>@else — @endif</dd></div>
        <div><dt>Status</dt><dd><span class="badge {{ $event->status === 'deactivated' ? 'retired' : $event->status }}">{{ $event->status === 'deapproved' ? 'Disapproved' : ucfirst($event->status) }}</span></dd></div>
        @include('admin.partials.content-videos-gallery', ['record' => $event])
        <div><dt>Version</dt><dd>{{ $event->version }}</dd></div>
        @if ($event->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $event->reviewed_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }} by {{ $event->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
    @include('admin.partials.content-timestamps', ['record' => $event])
    @include('admin.partials.content-photo-previews', ['record' => $event, 'photoRoute' => 'admin.events.photos.show'])
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ \Illuminate\Support\Carbon::parse($review->created_at)->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }}</dd></div>@endforeach</dl></div>
@endif
<x-admin.listing-app-preview :record="$event" module="events" />
@endsection
