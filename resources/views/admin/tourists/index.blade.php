@extends('admin.layout')
@section('title', 'Tourists')
@section('section-key', 'tourists')
@section('section-title', 'Tourists')
@section('content')
<x-admin.page-heading>
    <h1>Tourists</h1><p class="muted">Manage tourist users.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.tourists.create') }}">Add tourist</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.tourists.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Name or email"></label>
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['active' => 'Active', 'deactivated' => 'Deactivated'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.tourists.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Tourist', 'Email', 'Phone', 'Address', 'Status', 'Account', 'Actions']" empty-message="No tourists match these filters.">
        @foreach ($tourists as $tourist)
            <tr><td>{{ $tourist->user->name ?: 'Traveller' }}</td><td>{{ $tourist->user->email }}</td><td>{{ $tourist->phone }}</td><td>{{ $tourist->address }}</td><td><span class="badge {{ $tourist->status === 'deactivated' ? 'retired' : '' }}">{{ ucfirst($tourist->status) }}</span></td><td>{{ $tourist->user->is_active ? 'Active' : 'Inactive' }}</td><td><a href="{{ route('admin.tourists.show', $tourist) }}">View details</a></td></tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$tourists" />
</div>
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:175px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
