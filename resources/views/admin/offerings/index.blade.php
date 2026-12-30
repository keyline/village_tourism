@extends('admin.layout')
@section('title', 'Offerings')
@section('section-key', 'offerings')
@section('section-title', 'Offerings')
@section('content')
<x-admin.page-heading>
    <h1>Offerings</h1><p class="muted">Manage offering details and review status.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.offerings.create') }}">Add offering</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.offerings.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Offering name"></label>
        @include('admin.partials.state-filter', ['selectedStateId' => $filters['state_id'] ?? null])
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['pending' => 'Pending', 'approved' => 'Approved', 'deapproved' => 'Disapproved', 'deactivated' => 'Deactivated'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.offerings.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Offering', 'Offering type', 'District', 'Villages', 'Location details', 'Status', 'Photos', 'Timeline (IST)', 'Actions']" empty-message="No offerings match these filters.">
        @foreach ($offerings as $offering)
            <tr><td>{{ $offering->name }}</td><td>{{ $offering->offeringTypes->pluck('name')->join(', ') }}</td><td>{{ $offering->villages->first()?->district ?? '—' }}</td><td>{{ $offering->villages->pluck('name')->join(', ') }}</td><td>{{ $offering->location_text }}</td><td><span class="badge {{ $offering->status === 'deactivated' ? 'retired' : '' }}">{{ $offering->status === 'deapproved' ? 'Disapproved' : ucfirst($offering->status) }}</span></td><td>@include('admin.partials.content-photo-gallery', ['record' => $offering, 'photoRoute' => 'admin.offerings.photos.show', 'galleryId' => 'offering-photos-'.$offering->id])</td><td>@include('admin.partials.content-timestamps', ['record' => $offering])</td><td><a href="{{ route('admin.offerings.show', $offering) }}">View details</a></td></tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$offerings" />
</div>
@include('admin.partials.content-photo-gallery-script')
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:175px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
