@extends('admin.layout')
@section('title', 'Community Master')
@section('section-key', 'communities')
@section('section-title', 'Community Master')
@section('content')
<x-admin.page-heading>
    <h1>Community Master</h1><p class="muted">Manage individual community names.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.communities.create') }}">Add community</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <x-admin.search :action="route('admin.communities.index')" :query="$search" placeholder="Search community" />
    <x-admin.table :headers="['S. No.', 'Name', 'Status', 'Actions']" empty-message="No communities found.">
        @foreach ($communities as $community)
            <tr>
                <td>{{ $communities->firstItem() + $loop->index }}</td>
                <td>{{ $community->name }}</td>
                <td><span class="badge record-status {{ $community->status === 'active' ? '' : 'inactive' }}">{{ $community->status === 'active' ? 'Active' : 'Inactive' }}</span></td>
                <td><div class="row-actions">
                    @if ($community->status === 'active')
                        <a class="row-action" href="{{ route('admin.communities.edit', $community) }}" aria-label="Edit {{ $community->name }}"><svg class="icon" aria-hidden="true"><use href="#i-edit"/></svg>Edit</a>
                        <x-admin.confirm-dialog :action="route('admin.communities.disable', $community)" title="Deactivate community?" :message="'Deactivate '.$community->name.'? You can activate it again later.'" confirm-label="Deactivate"><x-slot:trigger><button class="row-action row-action--disable" type="button" aria-label="Deactivate {{ $community->name }}"><svg class="icon" aria-hidden="true"><use href="#i-disable"/></svg>Deactivate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @else
                        <x-admin.confirm-dialog :action="route('admin.communities.enable', $community)" title="Activate community?" :message="'Activate '.$community->name.'? It will be active again.'" confirm-label="Activate"><x-slot:trigger><button class="row-action row-action--enable" type="button" aria-label="Activate {{ $community->name }}"><svg class="icon" aria-hidden="true"><use href="#i-enable"/></svg>Activate</button></x-slot:trigger></x-admin.confirm-dialog>
                    @endif
                </div></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$communities" />
</div>
@endsection

