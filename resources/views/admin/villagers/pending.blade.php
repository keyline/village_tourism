@extends('admin.layout')
@section('title', 'Pending villager registrations')
@section('section-key', 'villagers')
@section('section-title', 'Villagers')
@section('content')
<div class="admin-heading"><div><h1>Pending registrations</h1><p class="muted">Villagers waiting for review.</p></div><a href="{{ route('admin.villagers.index') }}">All villagers</a></div>
<div class="admin-card">
    <x-admin.table :headers="['Name', 'Address', 'Phone', 'Selected village', 'Actions']" empty-message="No pending registrations.">
        @foreach ($registrations as $registration)
            <tr>
                <td>{{ $registration->user->name }}</td>
                <td>{{ $registration->address }}</td>
                <td>{{ $registration->phone }}</td>
                <td>{{ $registration->village->name }}<br><span class="muted">{{ $registration->village->district }}, {{ $registration->village->state }}</span></td>
                <td><a href="{{ route('admin.villagers.show', $registration) }}">Review</a></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$registrations" />
</div>
@endsection
