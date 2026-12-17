@extends('admin.layout')
@section('title', 'District')
@section('section-key', 'districts')
@section('section-title', 'District')
@section('content')
<x-admin.page-heading>
    <h1>District</h1><p class="muted">Manage districts under a state.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.districts.create') }}">Add district</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.districts.index')" :query="$search" :show-clear="(bool) $stateId" placeholder="Search district name">
        @include('admin.partials.state-filter', ['selectedStateId' => $stateId])
    </x-admin.search>
    <x-admin.table class="district-table" :headers="['S. No.', 'District', 'State', 'By air', 'By rail', 'Status', 'Actions']" empty-message="No districts found.">
        @foreach ($districts as $district)
            <tr>
                <td>{{ $districts->firstItem() + $loop->index }}</td>
                <td>{{ $district->name }}</td><td>{{ $district->state->name }}</td>
                <td><div class="district-linked-values">@forelse ($district->airports as $airport)<span>{{ $airport->name }}</span>@empty<span class="muted">&mdash;</span>@endforelse</div></td>
                <td><div class="district-linked-values">@forelse ($district->railStations as $station)<span>{{ $station->name }}</span>@empty<span class="muted">&mdash;</span>@endforelse</div></td>
                <td><span class="badge record-status {{ $district->status === 'active' ? '' : 'inactive' }}">{{ $district->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($district->status === 'active')
                        <a class="row-action" href="{{ route('admin.districts.edit', $district) }}" aria-label="Edit {{ $district->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.districts.disable', $district)" title="Deactivate district?" :message="'Deactivate '.$district->name.'? You can activate it again later.'" confirm-label="Deactivate">
                            <x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $district->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.districts.enable', $district)" title="Activate district?" :message="'Activate '.$district->name.'? It will be active again.'" confirm-label="Activate">
                            <x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $district->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$districts" />
</div>
@endsection
