@extends('admin.layout')
@section('title', 'Village')
@section('section-key', 'villages')
@section('section-title', 'Village')
@section('content')
<x-admin.page-heading>
    <h1>Village</h1><p class="muted">Manage locations, travel connections and availability.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.villages.create') }}">Add village</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.villages.index')" :query="$search" :show-clear="(bool) $stateId" placeholder="Search name or district">
        @include('admin.partials.state-filter', ['selectedStateId' => $stateId])
    </x-admin.search>
    <x-admin.table :headers="['S. No.', 'Location', 'Type', 'Taluka', 'District', 'State', 'Status', 'Actions']" empty-message="No villages found.">
        @foreach ($villages as $village)
            <tr>
                <td>{{ $villages->firstItem() + $loop->index }}</td>
                <td>{{ $village->name }}</td>
                <td>{{ $village->location_type ?? '—' }}</td>
                <td>{{ $village->taluka?->name ?? '—' }}</td>
                <td>{{ $village->district }}</td>
                <td>{{ $village->state }}</td>
                <td><span class="badge record-status {{ $village->status === 'active' ? '' : 'inactive' }}">{{ $village->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td>
                    <div class="row-actions">
                        @if ($village->status === 'active')
                            <a class="row-action" href="{{ route('admin.villages.edit', $village) }}" aria-label="Edit {{ $village->name }}">
                                <svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit
                            </a>
                            <x-admin.confirm-dialog :action="route('admin.villages.retire', $village)" title="Disable village?" :message="'Disable '.$village->name.'? It will be hidden from the village directory. You can enable it again at any time.'" confirm-label="Disable">
                                <x-slot:trigger>
                                    <button class="row-action row-action--disable" type="button" aria-label="Disable {{ $village->name }}">
                                        <svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Disable
                                    </button>
                                </x-slot:trigger>
                            </x-admin.confirm-dialog>
                        @else
                            <x-admin.confirm-dialog :action="route('admin.villages.enable', $village)" title="Enable village?" :message="'Enable '.$village->name.'? It will be available in the village directory again.'" confirm-label="Enable">
                                <x-slot:trigger>
                                    <button class="row-action row-action--enable" type="button" aria-label="Enable {{ $village->name }}">
                                        <svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Enable
                                    </button>
                                </x-slot:trigger>
                            </x-admin.confirm-dialog>
                        @endif
                    </div>
                </td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$villages" />
</div>
@endsection
