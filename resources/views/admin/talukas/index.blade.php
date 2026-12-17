@extends('admin.layout')
@section('title', 'Taluka')
@section('section-key', 'talukas')
@section('section-title', 'Taluka')
@section('content')
<x-admin.page-heading>
    <h1>Taluka</h1><p class="muted">Manage Talukas under a state and district.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.talukas.create') }}">Add Taluka</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.talukas.index')" :query="$search" :show-clear="(bool) $stateId" placeholder="Search Taluka name">
        @include('admin.partials.state-filter', ['selectedStateId' => $stateId])
    </x-admin.search>
    <x-admin.table :headers="['S. No.', 'Taluka', 'State', 'District', 'Status', 'Actions']" empty-message="No Talukas found.">
        @foreach ($talukas as $taluka)
            <tr>
                <td>{{ $talukas->firstItem() + $loop->index }}</td>
                <td>{{ $taluka->name }}</td>
                <td>{{ $taluka->state->name }}</td>
                <td>{{ $taluka->district->name }}</td>
                <td><span class="badge record-status {{ $taluka->status === 'active' ? '' : 'inactive' }}">{{ $taluka->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($taluka->status === 'active')
                        <a class="row-action" href="{{ route('admin.talukas.edit', $taluka) }}" aria-label="Edit {{ $taluka->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.talukas.disable', $taluka)" title="Deactivate Taluka?" :message="'Deactivate '.$taluka->name.'? You can activate it again later.'" confirm-label="Deactivate"><x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $taluka->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.talukas.enable', $taluka)" title="Activate Taluka?" :message="'Activate '.$taluka->name.'? It will be active again.'" confirm-label="Activate"><x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $taluka->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$talukas" />
</div>
@endsection
