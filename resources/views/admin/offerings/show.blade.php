@extends('admin.layout')
@section('title', 'Offering details')
@section('section-key', 'offerings')
@section('section-title', 'Offerings')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.offerings.index')" back-label="Back to offerings">
    <h1>{{ $offering->name }}</h1><p class="muted">Review offering details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details admin-card--listing">
    <div class="actions">
        @if ($offering->status === 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.offerings.reactivate', $offering)" title="Reactivate offering?" :message="'Reactivate '.$offering->name.'? It will return to the approved state after the approval checks pass.'" confirm-label="Reactivate"><input type="hidden" name="version" value="{{ $offering->version }}"><x-slot:trigger><button class="button" type="button">Reactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        <a class="button secondary" href="{{ route('admin.offerings.edit', $offering) }}">Edit</a>
        @if (in_array($offering->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.offerings.approve', $offering)" title="Approve offering?" :message="'Approve '.$offering->name.'? It can be disapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $offering->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($offering->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.offerings.deapprove', $offering)" title="Disapprove offering?" :message="'Disapprove '.$offering->name.'? It will leave the approved state.'" confirm-label="Disapprove"><input type="hidden" name="version" value="{{ $offering->version }}"><x-slot:trigger><button class="button secondary" type="button">Disapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($offering->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.offerings.deactivate', $offering)" title="Deactivate offering?" :message="'Deactivate '.$offering->name.'? It will be hidden. You can reactivate it later.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $offering->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <x-admin.listing-location-details :record="$offering" :tour="false" />
        <div class="registration-details-full"><dt>Short description</dt><dd>{{ $offering->short_description ?: '?' }}</dd></div>
        <div><dt>Offering types</dt><dd>{{ $offering->offeringTypes->pluck('name')->join(', ') }}</dd></div>
        <div class="registration-details-full"><dt>Long description</dt><dd><x-admin.listing-description :value="$offering->description" /></dd></div>
        <div><dt>State</dt><dd>{{ $offering->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $offering->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Villages</dt><dd>{{ $offering->villages->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Enterprises</dt><dd>{{ $offering->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Location details</dt><dd>{{ $offering->location_text }}</dd></div>
        <div class="registration-details-full"><dt>Link</dt><dd>@if ($offering->link)<a href="{{ $offering->link }}" target="_blank" rel="noopener noreferrer">{{ $offering->link }}</a>@else — @endif</dd></div>
        <div><dt>Status</dt><dd><span class="badge {{ $offering->status === 'deactivated' ? 'retired' : $offering->status }}">{{ $offering->status === 'deapproved' ? 'Disapproved' : ucfirst($offering->status) }}</span></dd></div>
        @include('admin.partials.content-videos-gallery', ['record' => $offering])
        <div><dt>Version</dt><dd>{{ $offering->version }}</dd></div>
        @if ($offering->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $offering->reviewed_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }} by {{ $offering->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
    @include('admin.partials.content-timestamps', ['record' => $offering])
    @include('admin.partials.content-photo-previews', ['record' => $offering, 'photoRoute' => 'admin.offerings.photos.show'])
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ \Illuminate\Support\Carbon::parse($review->created_at)->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }}</dd></div>@endforeach</dl></div>
@endif
<x-admin.listing-app-preview :record="$offering" module="offerings" />
@endsection
