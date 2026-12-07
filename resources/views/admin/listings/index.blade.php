@extends('admin.layout')
@section('title', 'Listings')
@section('section-key', 'listings')
@section('section-title', 'Listings')
@section('content')
<x-admin.page-heading>
    <h1>Listings</h1><p class="muted">Browse listings by type, location, category, owner and status.</p>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.listings.index') }}" class="directory-filters" role="search">
        <label>Type<input type="search" name="type" value="{{ $filters['type'] ?? '' }}" maxlength="100" placeholder="Listing type"></label>
        <label>Village<select name="village"><option value="">All villages</option>@foreach ($villages as $village)<option value="{{ $village->id }}" @selected(($filters['village'] ?? '') == $village->id)>{{ $village->name }} — {{ $village->district }}, {{ $village->state }}</option>@endforeach</select></label>
        <label>Category<select name="category"><option value="">All categories</option>@foreach ($categories as $category)<option value="{{ $category->id }}" @selected(($filters['category'] ?? '') == $category->id)>{{ $category->name }}</option>@endforeach</select></label>
        <label>Owner<select name="owner"><option value="">All owners</option>@foreach ($owners as $owner)<option value="{{ $owner->id }}" @selected(($filters['owner'] ?? '') == $owner->id)>{{ $owner->user->name }}</option>@endforeach</select></label>
        <label>Status<select name="status"><option value="">All statuses</option>@foreach (['draft' => 'Draft', 'pending' => 'Pending', 'approved' => 'Approved', 'rejected' => 'Rejected', 'retired' => 'Retired'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.listings.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Listing', 'Type', 'Village', 'Category', 'Owner', 'Status']" empty-message="No listings yet. Listing records will appear here when listing management is added." />
</div>
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:22px}.directory-filters label{display:grid;gap:6px;min-width:155px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
