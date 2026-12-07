@extends('admin.layout')
@section('title', 'Review villager registration')
@section('section-key', 'villagers')
@section('section-title', 'Villagers')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.villagers.pending')" back-label="Back to registrations">
    <h1>Villager registration</h1><p class="muted">Review the submitted details before making a decision.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--details">
    <x-admin.villager-actions :registration="$registration" :show-view="false" />
    <dl class="registration-details">
        <div><dt>Name</dt><dd>{{ $registration->user->name }}</dd></div>
        <div><dt>Address</dt><dd>{{ $registration->address }}</dd></div>
        <div><dt>Phone</dt><dd>{{ $registration->phone }}</dd></div>
        @if ($registration->villager_type)<div><dt>Villager type</dt><dd>{{ $registration->villager_type }}</dd></div>@endif
        @if ($registration->guide_type)<div><dt>Guide Type</dt><dd>{{ $registration->guide_type }}</dd></div>@endif
        @if ($registration->other_type)<div><dt>Type</dt><dd>{{ $registration->other_type }}</dd></div>@endif
        @if ($registration->villages->isNotEmpty())<div><dt>Locations</dt><dd>{{ $registration->villages->pluck('name')->join(', ') }}</dd></div>@endif
        <div><dt>Selected village</dt><dd>{{ $registration->village->name }}<br><span class="muted">{{ $registration->village->district }}, {{ $registration->village->state }}</span></dd></div>
        <div><dt>Submitted</dt><dd>{{ ($registration->submitted_at ?? $registration->created_at)->format('d M Y, H:i') }}</dd></div>
        <div><dt>Profile version</dt><dd>{{ $registration->submission_version }}</dd></div>
        <div><dt>Account</dt><dd>{{ $registration->user->is_active ? 'Active' : 'Inactive' }}</dd></div>
        <div><dt>Approval</dt><dd>{{ ucfirst($registration->approval_status) }}</dd></div>
        @if ($registration->reviewed_at)
            <div><dt>Reviewed by</dt><dd>{{ $registration->reviewer?->name ?? 'Former admin' }}</dd></div>
            <div><dt>Decision date</dt><dd>{{ $registration->reviewed_at->format('d M Y, H:i') }}</dd></div>
            @if ($registration->rejection_reason)<div><dt>Rejection reason</dt><dd>{{ $registration->rejection_reason }}</dd></div>@endif
        @endif
    </dl>
    @if ($registration->approval_status === 'pending')
        <div class="review-actions">
            @if ($canApprove)
                <x-admin.confirm-dialog :action="route('admin.villagers.approve', $registration)" title="Approve villager?" :message="'Approve '.$registration->user->name.'? This decision cannot be changed here.'" confirm-label="Approve">
                    <input type="hidden" name="submission_version" value="{{ $registration->submission_version }}">
                    <x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger>
                </x-admin.confirm-dialog>
            @else
                <p class="muted">Approval is unavailable because the account or selected village is inactive.</p>
            @endif
            <form method="post" action="{{ route('admin.villagers.reject', $registration) }}" class="reject-form">
                @csrf
                <input type="hidden" name="submission_version" value="{{ $registration->submission_version }}">
                <label for="rejection-reason">Rejection reason <span class="muted">(optional)</span></label>
                <textarea id="rejection-reason" name="rejection_reason" rows="3" maxlength="1000" aria-invalid="{{ $errors->has('rejection_reason') ? 'true' : 'false' }}" @if ($errors->has('rejection_reason')) aria-describedby="rejection-reason-error" @endif>{{ old('rejection_reason') }}</textarea>
                @error('rejection_reason')<p id="rejection-reason-error" role="alert">{{ $message }}</p>@enderror
                <button class="button danger" type="submit">Reject registration</button>
            </form>
        </div>
    @endif
</div>
@if ($reviews->isNotEmpty())
<div class="admin-card admin-card--details">
    <h2>Review history</h2>
    <dl class="registration-details">
    @foreach ($reviews as $review)
        <div><dt>Submission {{ $review->submission_version }}</dt><dd>{{ ucfirst($review->decision) }}<br><span class="muted">{{ $review->created_at }}</span>@if ($review->reason)<br>{{ $review->reason }}@endif</dd></div>
    @endforeach
    </dl>
</div>
@endif
@endsection
