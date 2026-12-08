@extends('admin.layout')
@section('title', 'Announcements')
@section('section-key', 'announcements')
@section('section-title', 'Announcements')
@section('content')
<x-admin.page-heading>
    <h1>Announcements</h1><p class="muted">In-app messages for active users. Scheduled messages become visible during their date range.</p>
    <x-slot:actions><a class="button" href="{{ route('admin.announcements.create') }}">Add announcement</a></x-slot:actions>
</x-admin.page-heading>
<div class="admin-card">
    <x-admin.table :headers="['Title', 'Priority', 'Audience', 'Event', 'Starts', 'Expires', 'Status', 'Actions']" empty-message="No announcements yet.">
        @foreach ($announcements as $announcement)
            <tr><td>{{ $announcement->title }}</td><td>{{ ucfirst($announcement->priority) }}</td><td>{{ $announcement->audienceLabel() }}</td><td>{{ $announcement->event?->name ?? '—' }}</td><td>{{ $announcement->starts_at->copy()->timezone('Asia/Kolkata')->format('d M Y, H:i') }}</td><td>{{ $announcement->expires_at->copy()->timezone('Asia/Kolkata')->format('d M Y, H:i') }}</td><td>{{ $announcement->displayStatus() }}</td><td><a href="{{ route('admin.announcements.show', $announcement) }}">View details</a></td></tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$announcements" />
</div>
@endsection
