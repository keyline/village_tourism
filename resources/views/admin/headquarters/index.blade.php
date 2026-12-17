@extends('admin.layout')
@section('title', 'HQ')
@section('section-key', 'headquarters')
@section('section-title', 'HQ')
@section('content')
<x-admin.page-heading>
    <h1>HQ</h1><p class="muted">Manage headquarters, one HQ per row.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.headquarters.create') }}">Add HQ</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.headquarters.index')" :query="$search" placeholder="Search HQ name" />
    <x-admin.table :headers="['S. No.', 'HQ', 'State', 'Status', 'Actions']" empty-message="No headquarters found.">
        @foreach ($headquarters as $headquarter)
            <tr>
                <td>{{ $headquarters->firstItem() + $loop->index }}</td>
                <td>{{ $headquarter->name }}</td>
                <td>{{ $headquarter->state?->name ?? '—' }}</td>
                <td><span class="badge record-status {{ $headquarter->status === 'active' ? '' : 'inactive' }}">{{ $headquarter->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($headquarter->status === 'active')
                        <a class="row-action" href="{{ route('admin.headquarters.edit', $headquarter) }}" aria-label="Edit {{ $headquarter->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.headquarters.disable', $headquarter)" title="Deactivate HQ?" :message="'Deactivate '.$headquarter->name.'? You can activate it again later.'" confirm-label="Deactivate">
                            <x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $headquarter->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.headquarters.enable', $headquarter)" title="Activate HQ?" :message="'Activate '.$headquarter->name.'? It will be active again.'" confirm-label="Activate">
                            <x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $headquarter->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger>
                        </x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$headquarters" />
</div>
@endsection
