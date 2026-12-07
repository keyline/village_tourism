@extends('admin.layout')
@section('title', 'Tour details')
@section('section-key', 'tours')
@section('section-title', 'Tours')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.tours.index')" back-label="Back to tours">
    <h1>{{ $tour->name }}</h1><p class="muted">Review tour details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details">
    <div class="actions">
        @if ($tour->status !== 'deactivated')<a class="button secondary" href="{{ route('admin.tours.edit', $tour) }}">Edit</a>@endif
        @if (in_array($tour->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.tours.approve', $tour)" title="Approve tour?" :message="'Approve '.$tour->name.'? It can be deapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $tour->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($tour->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.tours.deapprove', $tour)" title="Deapprove tour?" :message="'Deapprove '.$tour->name.'? It will leave the approved state.'" confirm-label="Deapprove"><input type="hidden" name="version" value="{{ $tour->version }}"><x-slot:trigger><button class="button secondary" type="button">Deapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($tour->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.tours.deactivate', $tour)" title="Deactivate tour?" :message="'Deactivate '.$tour->name.'? It will no longer be editable from this page.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $tour->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <div><dt>Listing category</dt><dd>{{ $tour->category->name }}</dd></div>
        <div><dt>Short description</dt><dd>{{ $tour->short_description }}</dd></div>
        <div><dt>Description</dt><dd>{{ $tour->description }}</dd></div>
        <div><dt>State</dt><dd>{{ $tour->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $tour->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Locations</dt><dd>{{ $tour->villages->pluck('name')->join(', ') ?: 'Needs village mapping' }}</dd></div>
        <div><dt>Villagers</dt><dd>{{ $tour->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        @if ($tour->source_location)<div><dt>Source location</dt><dd>{{ $tour->source_location }}</dd></div>@endif
        <div><dt>Communities</dt><dd>{{ $tour->communities->pluck('name')->join(', ') ?: '—' }}</dd></div>
        <div><dt>Type</dt><dd>{{ implode(', ', $tour->types) }}</dd></div>
        <div><dt>GPS</dt><dd>{{ $tour->latitude !== null ? $tour->latitude.', '.$tour->longitude : 'Not set' }}</dd></div>
        <div><dt>Status</dt><dd>{{ ucfirst($tour->status) }}</dd></div>
        @if ($tour->youtube_video_url)<div><dt>YouTube video</dt><dd><a href="{{ $tour->youtube_video_url }}" target="_blank" rel="noopener noreferrer">Watch on YouTube</a></dd></div>@endif
        <div><dt>Version</dt><dd>{{ $tour->version }}</dd></div>
        @if ($tour->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $tour->reviewed_at->format('d M Y, H:i') }} by {{ $tour->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ $review->created_at }}</dd></div>@endforeach</dl></div>
@endif
@endsection
