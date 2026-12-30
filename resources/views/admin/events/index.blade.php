@extends('admin.layout')
@section('title', 'Events')
@section('section-key', 'events')
@section('section-title', 'Events')
@section('content')
<x-admin.page-heading>
    <h1>Events</h1><p class="muted">Manage event details and review status.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.events.create') }}">Add event</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.events.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Event name"></label>
        @include('admin.partials.state-filter', ['selectedStateId' => $filters['state_id'] ?? null])
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['pending' => 'Pending', 'approved' => 'Approved', 'deapproved' => 'Disapproved', 'deactivated' => 'Deactivated'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.events.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Event', 'Type', 'Time range', 'District', 'Locations', 'Status', 'Photos', 'Timeline (IST)', 'Actions']" empty-message="No events match these filters.">
        @foreach ($events as $event)
            <tr>
                <td>{{ $event->name }}</td><td>{{ implode(', ', $event->types) }}</td>
                <td>{{ $event->timeLabel() }}</td><td>{{ $event->villages->first()?->district ?? '—' }}</td><td>{{ $event->villages->pluck('name')->join(', ') }}</td>
                <td><span class="badge {{ $event->status === 'deactivated' ? 'retired' : '' }}">{{ $event->status === 'deapproved' ? 'Disapproved' : ucfirst($event->status) }}</span></td>
                <td>@include('admin.partials.content-photo-gallery', ['record' => $event, 'photoRoute' => 'admin.events.photos.show', 'galleryId' => 'event-photos-'.$event->id])</td>
                <td>@include('admin.partials.content-timestamps', ['record' => $event])</td><td><a href="{{ route('admin.events.show', $event) }}">View details</a></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$events" />
</div>
@include('admin.partials.content-photo-gallery-script')
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:175px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
