@extends('admin.layout')
@section('title', 'Attractions')
@section('section-key', 'attractions')
@section('section-title', 'Attractions')
@section('content')
<x-admin.page-heading>
    <h1>Attractions</h1><p class="muted">Manage attraction details and review status.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.attractions.create') }}">Add attraction</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.attractions.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Attraction name"></label>
        @include('admin.partials.state-filter', ['selectedStateId' => $filters['state_id'] ?? null])
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['pending' => 'Pending', 'approved' => 'Approved', 'deapproved' => 'Disapproved', 'deactivated' => 'Deactivated'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.attractions.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Attraction', 'Type', 'District', 'Locations', 'Status', 'Photos', 'Timeline (IST)', 'Actions']" empty-message="No attractions match these filters.">
        @foreach ($attractions as $attraction)
            <tr>
                <td>{{ $attraction->name }}</td>
                <td>{{ implode(', ', $attraction->types) }}</td>
                <td>{{ $attraction->villages->first()?->district ?? '—' }}</td>
                <td>{{ $attraction->villages->pluck('name')->join(', ') }}</td>
                <td><span class="badge {{ $attraction->status === 'deactivated' ? 'retired' : '' }}">{{ $attraction->status === 'deapproved' ? 'Disapproved' : ucfirst($attraction->status) }}</span></td>
                <td>@include('admin.partials.content-photo-gallery', ['record' => $attraction, 'photoRoute' => 'admin.attractions.photos.show', 'galleryId' => 'attraction-photos-'.$attraction->id])</td><td>@include('admin.partials.content-timestamps', ['record' => $attraction])</td><td><a href="{{ route('admin.attractions.show', $attraction) }}">View details</a></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$attractions" />
</div>
@include('admin.partials.content-photo-gallery-script')
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:175px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
