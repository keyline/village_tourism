@extends('admin.layout')
@section('title', 'Accommodation details')
@section('section-key', 'accommodations')
@section('section-title', 'Accommodations')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.accommodations.index')" back-label="Back to accommodations">
    <h1>{{ $accommodation->name }}</h1><p class="muted">Review accommodation details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details admin-card--listing">
    <div class="actions">
        @if ($accommodation->status === 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.accommodations.reactivate', $accommodation)" title="Reactivate accommodation?" :message="'Reactivate '.$accommodation->name.'? It will return to the approved state after the approval checks pass.'" confirm-label="Reactivate"><input type="hidden" name="version" value="{{ $accommodation->version }}"><x-slot:trigger><button class="button" type="button">Reactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        <a class="button secondary" href="{{ route('admin.accommodations.edit', $accommodation) }}">Edit</a>
        @if (in_array($accommodation->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.accommodations.approve', $accommodation)" title="Approve accommodation?" :message="'Approve '.$accommodation->name.'? It can be disapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $accommodation->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($accommodation->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.accommodations.deapprove', $accommodation)" title="Disapprove accommodation?" :message="'Disapprove '.$accommodation->name.'? It will leave the approved state.'" confirm-label="Disapprove"><input type="hidden" name="version" value="{{ $accommodation->version }}"><x-slot:trigger><button class="button secondary" type="button">Disapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($accommodation->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.accommodations.deactivate', $accommodation)" title="Deactivate accommodation?" :message="'Deactivate '.$accommodation->name.'? It will be hidden. You can reactivate it later.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $accommodation->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <x-admin.listing-location-details :record="$accommodation" :tour="false" />
        <div class="registration-details-full"><dt>Long description</dt><dd><x-admin.listing-description :value="$accommodation->description" /></dd></div>
        <div class="registration-details-full"><dt>Short description</dt><dd>{{ $accommodation->short_description ?: '?' }}</dd></div>
        <div><dt>Accommodation type</dt><dd>{{ $accommodation->accommodationType->name }}</dd></div>
        <div><dt>State</dt><dd>{{ $accommodation->taluka?->state?->name ?? $accommodation->villages->first()?->state ?? '—' }}</dd></div>
        <div><dt>District</dt><dd>{{ $accommodation->taluka?->district?->name ?? $accommodation->villages->first()?->district ?? '—' }}</dd></div>
        <div><dt>Taluka/Block</dt><dd>{{ $accommodation->taluka?->name ?? '—' }}</dd></div>
        <div><dt>Locations</dt><dd>{{ $accommodation->villages->pluck('name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Enterprises</dt><dd>{{ $accommodation->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Contact numbers</dt><dd>{{ $accommodation->contacts->pluck('number')->join(', ') ?: '—' }}</dd></div>
        <div><dt>Status</dt><dd><span class="badge {{ $accommodation->status === 'deactivated' ? 'retired' : $accommodation->status }}">{{ $accommodation->status === 'deapproved' ? 'Disapproved' : ucfirst($accommodation->status) }}</span></dd></div>
        @include('admin.partials.content-videos-gallery', ['record' => $accommodation])
        <div><dt>Version</dt><dd>{{ $accommodation->version }}</dd></div>
        @if ($accommodation->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $accommodation->reviewed_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }} by {{ $accommodation->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
    @include('admin.partials.content-timestamps', ['record' => $accommodation])
    @include('admin.partials.content-photo-previews', ['record' => $accommodation, 'photoRoute' => 'admin.accommodations.photos.show'])
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ \Illuminate\Support\Carbon::parse($review->created_at)->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }}</dd></div>@endforeach</dl></div>
@endif
<x-admin.listing-app-preview :record="$accommodation" module="accommodations" />
@endsection
