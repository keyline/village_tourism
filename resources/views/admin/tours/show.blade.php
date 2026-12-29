@extends('admin.layout')
@section('title', 'Tour details')
@section('section-key', 'tours')
@section('section-title', 'Tours')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.tours.index')" back-label="Back to tours">
    <h1>{{ $tour->name }}</h1><p class="muted">Review tour details and status.</p>
</x-admin.page-heading>
@if ($tour->villages->isEmpty() && $tour->status !== 'approved')
    <p class="flash error" role="alert">Village mapping is missing. Edit this tour and select its villages before approval.</p>
@endif
<div class="admin-card admin-card--details admin-card--listing">
    <div class="actions">
        @if ($tour->status === 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.tours.reactivate', $tour)" title="Reactivate tour?" :message="'Reactivate '.$tour->name.'? It will return to the approved state after the approval checks pass.'" confirm-label="Reactivate"><input type="hidden" name="version" value="{{ $tour->version }}"><x-slot:trigger><button class="button" type="button" @disabled($tour->villages->isEmpty())>Reactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        <a class="button secondary" href="{{ route('admin.tours.edit', $tour) }}">Edit</a>
        @if (in_array($tour->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.tours.approve', $tour)" title="Approve tour?" :message="'Approve '.$tour->name.'? It can be disapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $tour->version }}"><x-slot:trigger><button class="button" type="button" @disabled($tour->villages->isEmpty())>Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($tour->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.tours.deapprove', $tour)" title="Disapprove tour?" :message="'Disapprove '.$tour->name.'? It will leave the approved state.'" confirm-label="Disapprove"><input type="hidden" name="version" value="{{ $tour->version }}"><x-slot:trigger><button class="button secondary" type="button">Disapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($tour->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.tours.deactivate', $tour)" title="Deactivate tour?" :message="'Deactivate '.$tour->name.'? It will be hidden. You can reactivate it later.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $tour->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <x-admin.listing-location-details :record="$tour" :tour="true" />
        <div><dt>Short description</dt><dd>{{ $tour->short_description }}</dd></div>
        <div class="registration-details-full"><dt>Long description</dt><dd><x-admin.listing-description :value="$tour->description" /></dd></div>
        <div><dt>State</dt><dd>{{ $tour->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $tour->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Locations</dt><dd>{{ $tour->villages->pluck('name')->join(', ') ?: 'Needs village mapping' }}</dd></div>
        <div><dt>Enterprises</dt><dd>{{ $tour->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        @if ($tour->source_location)<div><dt>Source location</dt><dd>{{ $tour->source_location }}</dd></div>@endif
        <div><dt>Communities</dt><dd>{{ $tour->communities->pluck('name')->join(', ') ?: '—' }}</dd></div>
        <div><dt>Type</dt><dd>{{ implode(', ', $tour->types) }}</dd></div>
        <div><dt>Latitudes</dt><dd>{{ $tour->villages->map(fn ($village) => $village->latitude ?? 'Not set')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Longitudes</dt><dd>{{ $tour->villages->map(fn ($village) => $village->longitude ?? 'Not set')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Status</dt><dd><span class="badge {{ $tour->status === 'deactivated' ? 'retired' : $tour->status }}">{{ $tour->status === 'deapproved' ? 'Disapproved' : ucfirst($tour->status) }}</span></dd></div>
        @include('admin.partials.content-videos-gallery', ['record' => $tour])
        <div><dt>Version</dt><dd>{{ $tour->version }}</dd></div>
        @if ($tour->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $tour->reviewed_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }} by {{ $tour->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
    @include('admin.partials.content-timestamps', ['record' => $tour])
    @include('admin.partials.content-photo-previews', ['record' => $tour, 'photoRoute' => 'admin.tours.photos.show'])
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ \Illuminate\Support\Carbon::parse($review->created_at)->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }}</dd></div>@endforeach</dl></div>
@endif
<x-admin.listing-app-preview :record="$tour" module="tours" />
@endsection
