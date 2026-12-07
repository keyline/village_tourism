@extends('admin.layout')
@section('title', 'Airport Master')
@section('section-key', 'airports')
@section('section-title', 'Airport Master')
@section('content')
<x-admin.page-heading>
    <h1>Airport Master</h1><p class="muted">Manage airports, one airport per row.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.airports.create') }}">Add airport</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.airports.index')" :query="$search" placeholder="Search airport name" />
    <x-admin.table :headers="['S. No.', 'Airport', 'Status', 'Actions']" empty-message="No airports found.">
        @foreach ($airports as $airport)
            <tr>
                <td>{{ $airports->firstItem() + $loop->index }}</td>
                <td>{{ $airport->name }}</td>
                <td><span class="badge record-status {{ $airport->status === 'active' ? '' : 'inactive' }}">{{ $airport->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($airport->status === 'active')
                        <a class="row-action" href="{{ route('admin.airports.edit', $airport) }}" aria-label="Edit {{ $airport->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.airports.disable', $airport)" title="Deactivate airport?" :message="'Deactivate '.$airport->name.'? You can activate it again later.'" confirm-label="Deactivate">
                            <x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $airport->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.airports.enable', $airport)" title="Activate airport?" :message="'Activate '.$airport->name.'? It will be active again.'" confirm-label="Activate">
                            <x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $airport->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$airports" />
</div>
@endsection
