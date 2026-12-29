@extends('admin.layout')
@section('title', 'Local Business details')
@section('section-key', 'local-businesses')
@section('section-title', 'Local Businesses')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.local-businesses.index')" back-label="Back to local businesses">
    <h1>{{ $localBusiness->name }}</h1><p class="muted">Review business details and status.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details admin-card--listing">
    <div class="actions">
        @if ($localBusiness->status === 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.local-businesses.reactivate', $localBusiness)" title="Reactivate local business?" :message="'Reactivate '.$localBusiness->name.'? It will return to the approved state after the approval checks pass.'" confirm-label="Reactivate"><input type="hidden" name="version" value="{{ $localBusiness->version }}"><x-slot:trigger><button class="button" type="button">Reactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        <a class="button secondary" href="{{ route('admin.local-businesses.edit', $localBusiness) }}">Edit</a>
        @if (in_array($localBusiness->status, ['pending', 'deapproved'], true))
            <x-admin.confirm-dialog :action="route('admin.local-businesses.approve', $localBusiness)" title="Approve local business?" :message="'Approve '.$localBusiness->name.'? It can be disapproved later.'" confirm-label="Approve"><input type="hidden" name="version" value="{{ $localBusiness->version }}"><x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($localBusiness->status === 'approved')
            <x-admin.confirm-dialog :action="route('admin.local-businesses.deapprove', $localBusiness)" title="Disapprove local business?" :message="'Disapprove '.$localBusiness->name.'? It will leave the approved state.'" confirm-label="Disapprove"><input type="hidden" name="version" value="{{ $localBusiness->version }}"><x-slot:trigger><button class="button secondary" type="button">Disapprove</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
        @if ($localBusiness->status !== 'deactivated')
            <x-admin.confirm-dialog :action="route('admin.local-businesses.deactivate', $localBusiness)" title="Deactivate local business?" :message="'Deactivate '.$localBusiness->name.'? It will be hidden. You can reactivate it later.'" confirm-label="Deactivate"><input type="hidden" name="version" value="{{ $localBusiness->version }}"><x-slot:trigger><button class="button danger" type="button">Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
        @endif
    </div>
    <dl class="registration-details">
        <x-admin.listing-location-details :record="$localBusiness" :tour="false" />
        <div class="registration-details-full"><dt>Short description</dt><dd>{{ $localBusiness->short_description ?: '?' }}</dd></div>
        <div><dt>Offering types</dt><dd>{{ $localBusiness->offeringTypes->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Product categories</dt><dd>{{ $localBusiness->productCategories->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Contact person</dt><dd>{{ $localBusiness->contact_person }}</dd></div>
        <div><dt>Contact number</dt><dd>{{ $localBusiness->contact_number }}</dd></div>
        <div class="registration-details-full"><dt>Long description</dt><dd><x-admin.listing-description :value="$localBusiness->description" /></dd></div>
        <div><dt>State</dt><dd>{{ $localBusiness->villages->first()?->state ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $localBusiness->villages->first()?->district ?? 'Not selected' }}</dd></div>
        <div><dt>Villages</dt><dd>{{ $localBusiness->villages->pluck('name')->join(', ') }}</dd></div>
        <div><dt>Enterprises</dt><dd>{{ $localBusiness->villagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Website</dt><dd>@if ($localBusiness->website)<a href="{{ $localBusiness->website }}" target="_blank" rel="noopener noreferrer">{{ $localBusiness->website }}</a>@else — @endif</dd></div>
        <div><dt>Status</dt><dd><span class="badge {{ $localBusiness->status === 'deactivated' ? 'retired' : $localBusiness->status }}">{{ $localBusiness->status === 'deapproved' ? 'Disapproved' : ucfirst($localBusiness->status) }}</span></dd></div>
        @include('admin.partials.content-videos-gallery', ['record' => $localBusiness])
        <div><dt>Version</dt><dd>{{ $localBusiness->version }}</dd></div>
        @if ($localBusiness->reviewed_at)<div><dt>Last reviewed</dt><dd>{{ $localBusiness->reviewed_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }} by {{ $localBusiness->reviewer?->name ?? 'Former admin' }}</dd></div>@endif
    </dl>
    @include('admin.partials.content-timestamps', ['record' => $localBusiness])
    @include('admin.partials.content-photo-previews', ['record' => $localBusiness, 'photoRoute' => 'admin.local-businesses.photos.show'])
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details"><h2>Review history</h2><dl class="registration-details">@foreach ($reviews as $review)<div><dt>Version {{ $review->version }}</dt><dd>{{ ucfirst($review->decision) }} · {{ \Illuminate\Support\Carbon::parse($review->created_at)->timezone('Asia/Kolkata')->format('d M Y, h:i A T') }}</dd></div>@endforeach</dl></div>
@endif
<style>.local-business-description{overflow-wrap:anywhere}.local-business-description> :first-child{margin-top:0}.local-business-description> :last-child{margin-bottom:0}</style>
<x-admin.listing-app-preview :record="$localBusiness" module="local-businesses" />
@endsection



