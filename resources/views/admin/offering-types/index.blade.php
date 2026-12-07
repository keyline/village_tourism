@extends('admin.layout')
@section('title', 'Offerings Type Master')
@section('section-key', 'offering-types')
@section('section-title', 'Offerings Type Master')
@section('content')
<x-admin.page-heading>
    <h1>Offerings Type Master</h1><p class="muted">Manage individual offering type names.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.offering-types.create') }}">Add type</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.offering-types.index')" :query="$search" placeholder="Search offering type" />
    <x-admin.table :headers="['S. No.', 'Name', 'Status', 'Actions']" empty-message="No offering types found.">
        @foreach ($types as $type)
            <tr>
                <td>{{ $types->firstItem() + $loop->index }}</td>
                <td>{{ $type->name }}</td>
                <td><span class="badge record-status {{ $type->status === 'active' ? '' : 'inactive' }}">{{ $type->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($type->status === 'active')
                        <a class="row-action" href="{{ route('admin.offering-types.edit', $type) }}" aria-label="Edit {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.offering-types.disable', $type)" title="Deactivate offering type?" :message="'Deactivate '.$type->name.'? You can activate it again later.'" confirm-label="Deactivate"><x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.offering-types.enable', $type)" title="Activate offering type?" :message="'Activate '.$type->name.'? It will be active again.'" confirm-label="Activate"><x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $type->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$types" />
</div>
@endsection
