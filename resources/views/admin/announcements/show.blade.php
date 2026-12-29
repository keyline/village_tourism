@extends('admin.layout')
@section('title', 'Announcement details')
@section('section-key', 'announcements')
@section('section-title', 'Announcements')
@section('content')
<x-admin.page-heading :back-url="route('admin.announcements.index')" back-label="Back to announcements">
    <h1>{{ $announcement->title }}</h1><p class="muted">{{ $announcement->displayStatus() }} in-app announcement.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details">
    <dl class="registration-details">
        <div class="registration-details-full"><dt>Notification Message</dt><dd>{{ $announcement->message }}</dd></div>
        <div><dt>Priority</dt><dd>{{ ucfirst($announcement->priority) }}</dd></div>
        <div><dt>Target Audience</dt><dd>{{ $announcement->audienceLabel() }}</dd></div>
        <div><dt>State</dt><dd>{{ $announcement->state?->name ?? 'Not selected' }}</dd></div>
        <div><dt>District</dt><dd>{{ $announcement->district?->name ?? 'Not selected' }}</dd></div>
        <div><dt>Villages</dt><dd>{{ $announcement->villages->pluck('name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Selected Enterprises</dt><dd>{{ $announcement->selectedVillagers->pluck('user.name')->join(', ') ?: 'Not selected' }}</dd></div>
        <div><dt>Event</dt><dd>{{ $announcement->event?->name ?? 'Not selected' }}</dd></div>
        <div><dt>Sending Type</dt><dd>{{ $announcement->sending_type === 'send_now' ? 'Send Now' : 'Schedule for Later' }}</dd></div>
        <div><dt>From</dt><dd>{{ $announcement->starts_at->copy()->timezone('Asia/Kolkata')->format('d M Y, H:i') }} IST</dd></div>
        <div><dt>To</dt><dd>{{ $announcement->ends_at?->copy()->timezone('Asia/Kolkata')->format('d M Y, H:i') ?? 'Until expiry' }}@if ($announcement->ends_at) IST @endif</dd></div>
        <div><dt>Expiry</dt><dd>{{ $announcement->expires_at->copy()->timezone('Asia/Kolkata')->format('d M Y, H:i') }} IST</dd></div>
        <div><dt>Created by</dt><dd>{{ $announcement->creator->name }}</dd></div>
    </dl>
</div>
@endsection
