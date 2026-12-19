@extends('admin.layout')
@section('title', 'App banners')
@section('section-key', 'app-banners')
@section('section-title', 'App Settings / Banners')
@section('content')
<x-admin.page-heading>
    <h1>App banners</h1><p class="muted">Manage the banners shown on Tourist Explore. Changes appear when the app opens or Explore is refreshed.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.app-banners.create') }}">Add banner</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <form class="admin-search" method="get" action="{{ route('admin.app-banners.index') }}" aria-label="Filter banners by state">
        <label class="state-filter" for="banner-state-filter">Show banners for
            <select id="banner-state-filter" name="state">
                <option value="">All banners</option>
                <option value="both" @selected($stateFilter === 'both')>Both only</option>
                @foreach ($states as $state)
                    <option value="{{ $state->id }}" @selected($stateFilter === (string) $state->id)>{{ $state->name }} + Both</option>
                @endforeach
            </select>
        </label>
        <button type="submit">Filter</button>
        @if ($stateFilter !== '')<a href="{{ route('admin.app-banners.index') }}">Clear</a>@endif
    </form>
    <x-admin.table :headers="['Order', 'Banner', 'State', 'Opens', 'Status', 'Updated', 'Actions']" empty-message="No banners yet. Add a banner to show it in the app.">
        @foreach ($banners as $banner)
            <tr>
                <td>{{ $banner->sort_order }}</td>
                <td><div class="app-banner-summary"><img src="{{ route('admin.app-banners.image', ['appBanner' => $banner, 'v' => $banner->version]) }}" alt="" width="112" height="68"><div>@if (filled($banner->eyebrow))<div class="eyebrow">{{ $banner->eyebrow }}</div>@endif<strong class="app-banner-summary-title">{{ $banner->title }}</strong></div></div></td>
                <td>{{ $banner->state_id === null ? 'Both' : $banner->stateRecord?->name }}</td>
                <td>{{ \App\Models\AppBanner::DESTINATIONS[$banner->destination] }}</td>
                <td><span class="badge record-status {{ $banner->status === 'active' ? '' : 'inactive' }}">{{ ucfirst($banner->status) }}</span></td>
                <td><time datetime="{{ $banner->updated_at->toIso8601String() }}">{{ $banner->updated_at->timezone('Asia/Kolkata')->format('d M Y, h:i A') }} IST</time></td>
                <td><a class="row-action" href="{{ route('admin.app-banners.edit', $banner) }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$banners" />
</div>
@endsection
