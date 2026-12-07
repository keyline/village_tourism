@extends('admin.layout')
@section('title', 'Rail Station Master')
@section('section-key', 'rail-stations')
@section('section-title', 'Rail Station Master')
@section('content')
<x-admin.page-heading>
    <h1>Rail Station Master</h1><p class="muted">Manage rail stations, one station per row.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.rail-stations.create') }}">Add rail station</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.rail-stations.index')" :query="$search" placeholder="Search rail station name" />
    <x-admin.table :headers="['S. No.', 'Rail station', 'Status', 'Actions']" empty-message="No rail stations found.">
        @foreach ($stations as $station)
            <tr>
                <td>{{ $stations->firstItem() + $loop->index }}</td>
                <td>{{ $station->name }}</td>
                <td><span class="badge record-status {{ $station->status === 'active' ? '' : 'inactive' }}">{{ $station->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($station->status === 'active')
                        <a class="row-action" href="{{ route('admin.rail-stations.edit', $station) }}" aria-label="Edit {{ $station->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.rail-stations.disable', $station)" title="Deactivate rail station?" :message="'Deactivate '.$station->name.'? You can activate it again later.'" confirm-label="Deactivate">
                            <x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $station->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.rail-stations.enable', $station)" title="Activate rail station?" :message="'Activate '.$station->name.'? It will be active again.'" confirm-label="Activate">
                            <x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $station->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$stations" />
</div>
@endsection
