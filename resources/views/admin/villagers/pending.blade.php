@extends('admin.layout')
@section('title', 'Enterprise registrations')
@section('section-key', 'villagers')
@section('section-title', 'Enterprises')
@section('content')
<x-admin.page-heading :back-url="route('admin.villagers.index')" back-label="Back to enterprises">
    <h1>Enterprise registrations</h1><p class="muted">Review registrations and manage enterprise access.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--list">
    <form method="get" action="{{ route('admin.villagers.pending') }}" class="admin-search villager-filter" autocomplete="off">
        <div class="admin-form-field admin-search__field"><label for="villager-search">Search</label><input id="villager-search" name="search" maxlength="100" value="{{ $search }}" placeholder="Search name, phone or village"></div>
        <div class="admin-form-field admin-search__field villager-filter__status"><label for="villager-status">Status</label><select id="villager-status" name="status" autocomplete="off">@foreach (['all' => 'All', 'pending' => 'Pending', 'approved' => 'Approved', 'rejected' => 'Rejected', 'active' => 'Active accounts', 'inactive' => 'Inactive accounts'] as $value => $label)<option value="{{ $value }}" @selected($status === $value)>{{ $label }}</option>@endforeach</select></div>
        <button type="submit" class="button">Filter</button>
        @if ($status !== 'all' || $search !== '')<a href="{{ route('admin.villagers.pending') }}">Reset</a>@endif
    </form>
    <x-admin.table class="villager-table" :headers="['Name', 'Address', 'Phone', 'Selected village', 'Approval', 'Account', 'Actions']" empty-message="No registrations match your filters.">
        @foreach ($registrations as $registration)
            <tr>
                <td>{{ $registration->user->name }}</td>
                <td>{{ $registration->address }}</td>
                <td>{{ $registration->phone }}</td>
                <td>{{ $registration->village?->name ?? 'Not selected' }}@if ($registration->village)<br><span class="muted">{{ $registration->village->district }}, {{ $registration->village->state }}</span>@endif</td>
                <td><span class="badge record-status {{ $registration->approval_status }}">{{ ucfirst($registration->approval_status) }}</span></td>
                <td><span class="badge record-status {{ $registration->user->is_active ? '' : 'inactive' }}">{{ $registration->user->is_active ? 'Active' : 'Inactive' }}</span></td>
                <td><x-admin.villager-actions :registration="$registration" /></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$registrations" />
</div>
@endsection
