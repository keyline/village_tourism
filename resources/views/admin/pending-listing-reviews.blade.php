@extends('admin.layout')
@section('title', 'Pending listing reviews')
@section('section-key', 'pending-listings')
@section('section-title', 'Pending listing reviews')
@section('content')
<x-admin.page-heading :back-url="route('home')" back-label="Back to dashboard">
    <h1>Pending listing reviews <span class="pending-review-total">{{ $listings->total() }}</span></h1>
    <p class="muted">Review new and updated submissions across all six listing types.</p>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.pending-listings.index') }}" class="directory-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Listing name"></label>
        <label>Listing type<select name="type"><option value="">All listing types</option>@foreach ($listingLabels as $module => $label)<option value="{{ $module }}" @selected(($filters['type'] ?? '') === $module)>{{ $label }}</option>@endforeach</select></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.pending-listings.index') }}">Clear</a>
    </form>
    <x-admin.table :headers="['Listing', 'Type', 'Created (IST)', 'Last updated (IST)', 'Action']" empty-message="No pending listings match these filters.">
        @foreach ($listings as $listing)
            <tr>
                <td>{{ $listing->name }}</td><td>{{ $listingLabels[$listing->module] }}</td>
                <td><time datetime="{{ $listing->created_at->toIso8601String() }}">{{ $listing->created_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A') }}</time></td>
                <td><time datetime="{{ $listing->updated_at->toIso8601String() }}">{{ $listing->updated_at->copy()->timezone('Asia/Kolkata')->format('d M Y, h:i A') }}</time></td>
                <td><a href="{{ route('admin.'.$listing->module.'.show', $listing->id) }}">Review details</a></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$listings" />
</div>
<style>.directory-filters{display:flex;align-items:end;flex-wrap:wrap;gap:12px;margin-bottom:18px}.directory-filters label{display:grid;gap:6px;min-width:min(175px,100%);flex:1;color:#365342;font-size:12px;font-weight:700}.directory-filters input,.directory-filters select{width:100%;min-height:38px;padding:8px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.directory-filters a{padding:10px;color:#285b3c}</style>
@endsection
