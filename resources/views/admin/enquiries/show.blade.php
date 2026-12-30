@extends('admin.layout')
@section('title', 'Enquiry details')
@section('section-key', 'enquiries')
@section('section-title', 'Enquiries')
@section('content')
<x-admin.page-heading class="admin-heading--details" :back-url="route('admin.enquiries.index')" back-label="Back to enquiries">
    <h1>{{ $enquiry->displayListingName() }}</h1><p class="muted">ENQ-{{ str_pad((string) $enquiry->id, 6, '0', STR_PAD_LEFT) }} &middot; {{ $listingLabels[$enquiry->module] ?? $enquiry->module }}</p>
    @if ($enquiry->currentListingName() === null)
        <p class="muted">Listing unavailable</p>
    @elseif ($enquiry->currentListingName() !== $enquiry->listing_name)
        <p class="muted">Enquired as: {{ $enquiry->listing_name }}</p>
    @endif
</x-admin.page-heading>
<div class="admin-card admin-card--compact admin-card--details enquiry-detail">
    <dl class="registration-details">
        <div><dt>Traveller</dt><dd>{{ $enquiry->name }}</dd></div>
        <div><dt>Status</dt><dd><span class="badge {{ $enquiry->status === 'pending' ? 'pending' : '' }}">{{ $enquiry->status === 'pending' ? ($enquiry->recipients->isEmpty() ? 'Needs assignment' : 'Pending response') : 'Replied' }}</span></dd></div>
        <div><dt>Email</dt><dd>{{ $enquiry->email }}</dd></div>
        <div><dt>Phone</dt><dd>{{ $enquiry->phone ?: 'Not provided' }}</dd></div>
        <div><dt>Location</dt><dd>{{ $enquiry->listing_location }}</dd></div>
        <div><dt>Received (IST)</dt><dd>{{ $enquiry->created_at->timezone('Asia/Kolkata')->format('d M Y, h:i A') }}</dd></div>
        <div class="registration-details-full"><dt>Assigned Enterprises</dt><dd>{{ $enquiry->recipients->map(fn ($recipient) => $recipient->user?->name ?: 'Host')->join(', ') ?: 'No current host. SETU can respond to this enquiry.' }}</dd></div>
    </dl>
    <section class="enquiry-block" aria-labelledby="enquiry-message-heading">
        <h2 id="enquiry-message-heading">Traveller enquiry</h2><p class="enquiry-message">{{ $enquiry->message }}</p>
    </section>
    @if ($enquiry->status === 'replied')
        <section class="enquiry-block enquiry-response" aria-labelledby="enquiry-reply-heading">
            <h2 id="enquiry-reply-heading">Saved reply</h2><p class="enquiry-message">{{ $enquiry->reply_message }}</p>
            <p class="muted">Replied by {{ $enquiry->responder?->name ?: $enquiry->replied_name }} &middot; {{ $enquiry->replied_at?->timezone('Asia/Kolkata')->format('d M Y, h:i A') }} IST</p>
            <p class="muted">Shown to the tourist as {{ $enquiry->replied_name }}. This reply cannot be overwritten.</p>
        </section>
    @else
        @if ($enquiry->recipients->isEmpty())
            <section class="enquiry-block">
                <h2>Assign an enterprise</h2>
                <p class="muted">Reply as SETU below, or assign this enquiry to approved enterprises from villages linked to this listing.</p>
                @if ($candidates->isNotEmpty())
                    <form method="post" action="{{ route('admin.enquiries.assign', $enquiry) }}" class="form admin-form--compact">
                        @csrf
                        <x-admin.multi-select name="villager_ids" label="Enterprises" :options="$candidates->map(fn ($profile) => (object) ['id' => $profile->id, 'name' => $profile->user->name])" :selected="old('villager_ids', [])" />
                        <div class="actions"><button class="button secondary" type="submit">Assign enquiry</button></div>
                    </form>
                @else
                    <p class="muted">No eligible enterprises are available. The SETU team can reply directly.</p>
                @endif
                @error('villager_ids')<p class="error" role="alert">{{ $message }}</p>@enderror
                @error('villager_ids.*')<p class="error" role="alert">{{ $message }}</p>@enderror
            </section>
        @endif
        <form method="post" action="{{ route('admin.enquiries.reply', $enquiry) }}" class="form admin-form--compact enquiry-block">
            @csrf
            <h2>Reply as SETU team</h2>
            <p class="muted">The tourist can read your response in My Activity. One final reply can be sent by admin or an assigned Enterprise.</p>
            <label class="admin-form-field" for="enquiry-reply">Your reply<textarea id="enquiry-reply" name="message" rows="4" maxlength="2000" required aria-describedby="enquiry-reply-help">{{ old('message') }}</textarea></label>
            <small id="enquiry-reply-help" class="muted">Maximum 2,000 characters. Replies are saved with your identity and time.</small>
            @error('message')<p class="error" role="alert">{{ $message }}</p>@enderror
            <div class="actions"><button class="button" type="submit">Send reply</button><a href="{{ route('admin.enquiries.index') }}">Back to enquiries</a></div>
        </form>
    @endif
</div>
@endsection
