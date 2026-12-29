@extends('admin.layout')
@section('title', 'Attraction details')
@section('section-key', 'attractions')
@section('section-title', 'Attractions')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.attractions.index')" back-label="Back to attractions">
    <h1>{{ $attraction->name }}</h1><p class="muted">Review attraction details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details admin-card--listing">
    <div class="actions">
        @if ($attraction->status === 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.attractions.reactivate', $attraction)" title="Reactivate attraction?" :message="'Reactivate '.$attraction->name.'? It will return to the approved state after the approval checks pass.'" confirm-label="Reactivate"><input type="hidden" name="version" value="{{ $attraction->version }}"><x-slot:trigger><button class="button" type="button">Reactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        <a class="button secondary" href="{{ route('admin.attractions.edit', $attraction) }}">Edit</a>
        @if (in_array($attraction->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.attractions.approve', $attraction)" title="Approve attraction?" :message="'Approve '.$attraction->name.'? It can be disapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $attraction->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($attraction->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.attractions.deapprove', $attraction)" title="Disapprove attraction?" :message="'Disapprove '.$attraction->name.'? It will leave the approved state.'" confirm-label="Disapprove"><input type="hidden" name="version" value="{{ $attraction->version }}"><x-slot:trigger><button class="button secondary" type="button">Disapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($attraction->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.attractions.deactivate', $attraction)" title="Deactivate attraction?" :message="'Deactivate '.$attraction->name.'? It will be hidden. You can reactivate it later.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $attraction->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <x-admin.listing-location-details :record="$attraction" :tour="false" />
        <div><dt>Short description</dt><dd>{{ $attraction->short_description }}</dd></div>
        <div class="registration-details-full"><dt>Long description</dt><dd><x-admin.listing-description :value="$attraction->description" /></dd></div>
        <div><dt>State</dt><dd>{{ $attraction->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $attraction->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Locations</dt><dd>{{ $attraction->villages->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Enterprises</dt><dd>{{ $attraction->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Type</dt><dd>{{ implode(', ', $attraction->types) }}</dd></div>
        <div><dt>Status</dt><dd><span class="badge {{ $attraction->status === 'deactivated' ? 'retired' : $attraction->status }}">{{ $attraction->status === 'deapproved' ? 'Disapproved' : ucfirst($attraction->status) }}</span></dd></div>
        @include('admin.partials.content-videos-gallery', ['record' => $attraction])
        <div><dt>Version</dt><dd>{{ $attraction->version }}</dd></div>
        @if ($attraction->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $attraction->reviewed_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }} by {{ $attraction->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
    @include('admin.partials.content-timestamps', ['record' => $attraction])
    @include('admin.partials.content-photo-previews', ['record' => $attraction, 'photoRoute' => 'admin.attractions.photos.show'])
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ \Illuminate\Support\Carbon::parse($review->created_at)->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }}</dd></div>@endforeach</dl></div>
@endif
<x-admin.listing-app-preview :record="$attraction" module="attractions" />
@endsection
