@extends('admin.layout')
@section('title', 'State Master')
@section('section-key', 'states')
@section('section-title', 'State Master')
@section('content')
<x-admin.page-heading>
    <h1>State Master</h1><p class="muted">Manage availability of Odisha and Jharkhand.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.table :headers="['S. No.', 'State', 'Status', 'Actions']" empty-message="No states found.">
        @foreach ($states as $state)
            <tr>
                <td>{{ $loop->iteration }}</td>
                <td>{{ $state->name }}</td>
                <td><span class="badge record-status {{ $state->status === 'active' ? '' : 'inactive' }}">{{ $state->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($state->status === 'active')
                        <x-admin.confirm-dialog :action="route('admin.states.disable', $state)" title="Deactivate state?" :message="'Deactivate '.$state->name.'? It will be unavailable for new districts and Talukas.'" confirm-label="Deactivate"><x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $state->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.states.enable', $state)" title="Activate state?" :message="'Activate '.$state->name.'? It will be available for new districts and Talukas.'" confirm-label="Activate"><x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $state->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
</div>
@endsection
