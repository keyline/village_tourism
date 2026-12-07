@extends('admin.layout')
@section('title', 'Local Business details')
@section('section-key', 'local-businesses')
@section('section-title', 'Local Businesses')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.local-businesses.index')" back-label="Back to local businesses">
    <h1>{{ $localBusiness->name }}</h1><p class="muted">Review business details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details">
    <div class="actions">
        @if ($localBusiness->status !== 'deactivated')<a class="button secondary" href="{{ route('admin.local-businesses.edit', $localBusiness) }}">Edit</a>@endif
        @if (in_array($localBusiness->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.local-businesses.approve', $localBusiness)" title="Approve local business?" :message="'Approve '.$localBusiness->name.'? It can be deapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $localBusiness->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($localBusiness->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.local-businesses.deapprove', $localBusiness)" title="Deapprove local business?" :message="'Deapprove '.$localBusiness->name.'? It will leave the approved state.'" confirm-label="Deapprove"><input type="hidden" name="version" value="{{ $localBusiness->version }}"><x-slot:trigger><button class="button secondary" type="button">Deapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($localBusiness->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.local-businesses.deactivate', $localBusiness)" title="Deactivate local business?" :message="'Deactivate '.$localBusiness->name.'? It will no longer be editable from this page.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $localBusiness->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <div><dt>Listing category</dt><dd>{{ $localBusiness->category->name }}</dd></div>
        <div><dt>Offering types</dt><dd>{{ $localBusiness->offeringTypes->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Product categories</dt><dd>{{ $localBusiness->productCategories->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Contact person</dt><dd>{{ $localBusiness->contact_person }}</dd></div>
        <div><dt>Contact number</dt><dd>{{ $localBusiness->contact_number }}</dd></div>
        <div class="registration-details-full"><dt>Description</dt><dd class="local-business-description">{!! $descriptionHtml !!}</dd></div>
        <div><dt>State</dt><dd>{{ $localBusiness->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $localBusiness->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Villages</dt><dd>{{ $localBusiness->villages->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Villagers</dt><dd>{{ $localBusiness->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Website</dt><dd>@if ($localBusiness->website)<a href="{{ $localBusiness->website }}" target="_blank" rel="noopener noreferrer">{{ $localBusiness->website }}</a>@else — @endif</dd></div>
        <div><dt>Status</dt><dd>{{ ucfirst($localBusiness->status) }}</dd></div>
        @if ($localBusiness->youtube_video_url)<div><dt>YouTube video</dt><dd><a href="{{ $localBusiness->youtube_video_url }}" target="_blank" rel="noopener noreferrer">Watch on YouTube</a></dd></div>@endif
        <div><dt>Version</dt><dd>{{ $localBusiness->version }}</dd></div>
        @if ($localBusiness->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $localBusiness->reviewed_at->format('d M Y, H:i') }} by {{ $localBusiness->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ $review->created_at }}</dd></div>@endforeach</dl></div>
@endif
<style>.local-business-description{overflow-wrap:anywhere}.local-business-description> :first-child{margin-top:0}.local-business-description> :last-child{margin-bottom:0}</style>
@endsection



