@extends('admin.layout')
@section('title', 'Review villager registration')
@section('section-key', 'villagers')
@section('section-title', 'Villagers')
@section('content')
<div class="admin-heading"><div><h1>Villager registration</h1><p class="muted">Review the submitted details before making a decision.</p></div><a href="{{ route('admin.villagers.index') }}">Back to villagers</a></div>
<div class="admin-card">
    <dl class="registration-details">
        <div><dt>Name</dt><dd>{{ $registration->user->name }}</dd></div>
        <div><dt>Address</dt><dd>{{ $registration->address }}</dd></div>
        <div><dt>Phone</dt><dd>{{ $registration->phone }}</dd></div>
        <div><dt>Selected village</dt><dd>{{ $registration->village->name }}<br><span class="muted">{{ $registration->village->district }}, {{ $registration->village->state }}</span></dd></div>
        <div><dt>Approval status</dt><dd>{{ ucfirst($registration->approval_status) }}</dd></div>
        <div><dt>Account status</dt><dd>{{ $registration->user->is_active ? 'Active' : 'Deactivated' }}</dd></div>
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
                    <x-slot:trigger><button class="button" type="button">Approve</button></x-slot:trigger>
                </x-admin.confirm-dialog>
            @else
                <p class="muted">Approval is unavailable because the account or selected village is inactive.</p>
            @endif
            <form method="post" action="{{ route('admin.villagers.reject', $registration) }}" class="reject-form">
                @csrf
                <label for="rejection-reason">Rejection reason <span class="muted">(optional)</span></label>
                <textarea id="rejection-reason" name="rejection_reason" rows="3" maxlength="1000" aria-invalid="{{ $errors->has('rejection_reason') ? 'true' : 'false' }}" @if ($errors->has('rejection_reason')) aria-describedby="rejection-reason-error" @endif>{{ old('rejection_reason') }}</textarea>
                @error('rejection_reason')<p id="rejection-reason-error" role="alert">{{ $message }}</p>@enderror
                <button class="button danger" type="submit">Reject registration</button>
            </form>
        </div>
    @endif
</div>
<style>
    .registration-details{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:20px;margin:0}.registration-details div{min-width:0}.registration-details dt{color:#698272;font-size:12px;font-weight:700}.registration-details dd{margin:6px 0 0;overflow-wrap:anywhere}.review-actions{display:grid;justify-items:start;gap:22px;margin-top:30px;padding-top:24px;border-top:1px solid #e7ebe3}.reject-form{display:grid;gap:9px;width:min(100%,600px)}.reject-form label{font-weight:700}.reject-form textarea{width:100%;padding:10px 12px;border:1px solid #bbcbbb;border-radius:8px;font:inherit}.reject-form textarea[aria-invalid=true]{border-color:#a53d35}.reject-form p[role=alert]{margin:0;color:#a53d35;font-size:.85rem}.reject-form button{justify-self:start}@media(max-width:650px){.registration-details{grid-template-columns:1fr}}
</style>
@endsection
