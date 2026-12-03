@extends('admin.layout')
@section('title', 'Villages')
@section('section-key', 'villages')
@section('section-title', 'Villages')
@section('content')
<div class="admin-heading"><div><h1>Villages</h1><p class="muted">Manage destinations and preserve retired records.</p></div><a class="button" href="{{ route('admin.villages.create') }}">Add village</a></div>
<div class="admin-card">
    <x-admin.search :action="route('admin.villages.index')" :query="$search" placeholder="Search name, district or state" />
    <div style="height:20px"></div>
    <x-admin.table :headers="['Village', 'District', 'State', 'Status', 'Actions']" empty-message="No villages found.">
        @foreach ($villages as $village)
            <tr><td>{{ $village->name }}</td><td>{{ $village->district }}</td><td>{{ $village->state }}</td><td><span class="badge {{ $village->status === 'retired' ? 'retired' : '' }}">{{ ucfirst($village->status) }}</span></td><td><div class="actions">@if ($village->status === 'active')<a href="{{ route('admin.villages.edit', $village) }}">Edit</a><x-admin.confirm-dialog :action="route('admin.villages.retire', $village)" title="Retire village?" :message="'Retire '.$village->name.'? Its record will be preserved.'" confirm-label="Retire"><x-slot:trigger><button class="button danger" type="button">Retire</button></x-slot:trigger></x-admin.confirm-dialog>@else<span class="muted">Retired</span>@endif</div></td></tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$villages" />
</div>
@endsection

