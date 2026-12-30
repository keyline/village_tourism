@extends('admin.layout')
@section('title', 'Tours')
@section('section-key', 'tours')
@section('section-title', 'Tours')
@section('content')
<x-admin.page-heading>
    <h1>Tours</h1><p class="muted">Manage tour details and review status.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.tours.create') }}">Add tour</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.tours.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Tour name"></label>
        @include('admin.partials.state-filter', ['selectedStateId' => $filters['state_id'] ?? null])
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['pending' => 'Pending', 'approved' => 'Approved', 'deapproved' => 'Disapproved', 'deactivated' => 'Deactivated'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.tours.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Tour', 'Type', 'Locations', 'Communities', 'Status', 'Photos', 'Timeline (IST)', 'Actions']" empty-message="No tours match these filters.">
        @foreach ($tours as $tour)
            <tr><td>{{ $tour->name }}</td><td>{{ implode(', ', $tour->types) }}</td><td>{{ $tour->villages->pluck('name')->join(', ') ?: 'Needs village mapping' }}</td><td>{{ $tour->communities->pluck('name')->join(', ') ?: '—' }}</td><td><span class="badge {{ $tour->status === 'deactivated' ? 'retired' : '' }}">{{ $tour->status === 'deapproved' ? 'Disapproved' : ucfirst($tour->status) }}</span></td><td>@include('admin.partials.content-photo-gallery', ['record' => $tour, 'photoRoute' => 'admin.tours.photos.show', 'galleryId' => 'tour-photos-'.$tour->id])</td><td>@include('admin.partials.content-timestamps', ['record' => $tour])</td><td><a href="{{ route('admin.tours.show', $tour) }}">View details</a></td></tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$tours" />
</div>
@include('admin.partials.content-photo-gallery-script')
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:175px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
