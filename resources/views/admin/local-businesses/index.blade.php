@extends('admin.layout')
@section('title', 'Local Businesses')
@section('section-key', 'local-businesses')
@section('section-title', 'Local Businesses')
@section('content')
<x-admin.page-heading>
    <h1>Local Businesses</h1><p class="muted">Manage business details and review status.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.local-businesses.create') }}">Add local business</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.local-businesses.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Local Business name"></label>
        @include('admin.partials.state-filter', ['selectedStateId' => $filters['state_id'] ?? null])
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['pending' => 'Pending', 'approved' => 'Approved', 'deapproved' => 'Disapproved', 'deactivated' => 'Deactivated'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.local-businesses.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Local business', 'Offering type', 'Product categories', 'District', 'Villages', 'Contact', 'Status', 'Photos', 'Timeline (IST)', 'Actions']" empty-message="No local businesses match these filters.">
        @foreach ($localBusinesses as $localBusiness)
            <tr><td>{{ $localBusiness->name }}</td><td>{{ $localBusiness->offeringTypes->pluck('name')->join(', ') }}</td><td>{{ $localBusiness->productCategories->pluck('name')->join(', ') }}</td><td>{{ $localBusiness->villages->first()?->district ?? '—' }}</td><td>{{ $localBusiness->villages->pluck('name')->join(', ') }}</td><td>{{ $localBusiness->contact_person }}<br>{{ $localBusiness->contact_number }}</td><td><span class="badge {{ $localBusiness->status === 'deactivated' ? 'retired' : '' }}">{{ $localBusiness->status === 'deapproved' ? 'Disapproved' : ucfirst($localBusiness->status) }}</span></td><td>@include('admin.partials.content-photo-gallery', ['record' => $localBusiness, 'photoRoute' => 'admin.local-businesses.photos.show', 'galleryId' => 'local-business-photos-'.$localBusiness->id])</td><td>@include('admin.partials.content-timestamps', ['record' => $localBusiness])</td><td><a href="{{ route('admin.local-businesses.show', $localBusiness) }}">View details</a></td></tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$localBusinesses" />
</div>
@include('admin.partials.content-photo-gallery-script')
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:175px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection



