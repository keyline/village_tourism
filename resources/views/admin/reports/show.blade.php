@extends('admin.layout')
@section('title', $details['title'])
@section('section-key', 'reports')
@section('section-title', 'Reports')
@section('content')
<x-admin.page-heading :back-url="route('admin.reports.index')" back-label="Back to reports">
    <p class="eyebrow">Reports</p><h1>{{ $details['title'] }}</h1><p class="muted">{{ $details['description'] }}</p>
</x-admin.page-heading>
<div class="admin-card">
    <form method="get" action="{{ route('admin.reports.show', $report) }}" class="report-filters" role="search">
        <label>Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="{{ $details['search'] }}"></label>
        @if ($report === 'pending-approvals')<label>Queue<select name="type"><option value="">All approvals</option><option value="villagers" @selected(($filters['type'] ?? '') === 'villagers')>Enterprises</option><option value="listings" @selected(($filters['type'] ?? '') === 'listings')>Listings</option></select></label>@endif
        <label>From<input type="date" name="from" value="{{ $filters['from'] ?? '' }}"></label>
        <label>To<input type="date" name="to" value="{{ $filters['to'] ?? '' }}"></label>
        <button class="button" type="submit">Apply filters</button><a href="{{ route('admin.reports.show', $report) }}">Clear</a>
    </form>
    <p class="report-note">Report data will appear here when its source is connected. Personal contact details are excluded from this layout.</p>
    <x-admin.table :headers="$details['columns']" empty-message="No report data available yet." />
</div>
<style>.report-filters{display:flex;flex-wrap:wrap;align-items:end;gap:12px;margin-bottom:18px}.report-filters label{display:grid;gap:6px;min-width:145px;flex:1;color:#365342;font-size:.85rem;font-weight:700}.report-filters input,.report-filters select{width:100%;min-height:41px;padding:9px 11px;border:1px solid #bbcbbb;border-radius:8px;background:#fff;color:#24382f;font:inherit}.report-filters a{padding:10px;color:#285b3c}.report-note{margin:0 0 18px;padding:12px 14px;border-radius:9px;background:#f3f7f1;color:#526558;font-size:.85rem}</style>
@endsection
