@extends('admin.layout')
@section('title', 'Enquiries')
@section('section-key', 'enquiries')
@section('section-title', 'Enquiries')
@section('content')
<x-admin.page-heading>
    <h1>Enquiries</h1><p class="muted">Review traveller requests and respond as the SETU team.</p>
</x-admin.page-heading>
<div class="admin-card admin-card--compact">
    <form method="get" action="{{ route('admin.enquiries.index') }}" class="enquiry-filters" role="search">
        <label class="admin-form-field">Search<input type="search" name="search" value="{{ $filters['search'] ?? '' }}" maxlength="100" placeholder="Listing, traveller name or email"></label>
        <label class="admin-form-field">Status<select name="status"><option value="">All statuses</option>@foreach (['needs_assignment' => 'Needs assignment', 'pending' => 'Pending response', 'replied' => 'Replied'] as $value => $label)<option value="{{ $value }}" @selected(($filters['status'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <label class="admin-form-field">Listing type<select name="module"><option value="">All listing types</option>@foreach ($listingLabels as $value => $label)<option value="{{ $value }}" @selected(($filters['module'] ?? '') === $value)>{{ $label }}</option>@endforeach</select></label>
        <div class="actions"><button class="button" type="submit">Apply filters</button><a href="{{ route('admin.enquiries.index') }}">Clear</a></div>
    </form>
    <p class="muted">{{ $enquiries->total() }} {{ $enquiries->total() === 1 ? 'enquiry' : 'enquiries' }}</p>
    <x-admin.table :headers="['Listing', 'Traveller', 'Enquiry', 'Status', 'Timeline (IST)', 'Actions']" empty-message="No enquiries match these filters.">
        @foreach ($enquiries as $enquiry)
            <tr>
                <td><strong>{{ $enquiry->displayListingName() }}</strong><small class="enquiry-meta">{{ $listingLabels[$enquiry->module] ?? $enquiry->module }}</small>@if ($enquiry->currentListingName() === null)<small class="enquiry-meta">Listing unavailable</small>@endif</td>
                <td>{{ $enquiry->name }}<small class="enquiry-meta">{{ $enquiry->email }}</small></td>
                <td><span class="enquiry-snippet">{{ $enquiry->message }}</span><small class="enquiry-meta">ENQ-{{ str_pad((string) $enquiry->id, 6, '0', STR_PAD_LEFT) }}</small></td>
                <td><span class="badge {{ $enquiry->status === 'pending' ? 'pending' : '' }}">{{ $enquiry->status === 'pending' ? ($enquiry->recipients_count === 0 ? 'Needs assignment' : 'Pending response') : 'Replied' }}</span></td>
                <td><small class="enquiry-meta">Received: {{ $enquiry->created_at->timezone('Asia/Kolkata')->format('d M Y, h:i A') }}</small>@if ($enquiry->replied_at)<small class="enquiry-meta">Replied: {{ $enquiry->replied_at->timezone('Asia/Kolkata')->format('d M Y, h:i A') }}</small>@endif</td>
                <td><a href="{{ route('admin.enquiries.show', $enquiry) }}">{{ $enquiry->status === 'pending' ? 'View / reply' : 'View details' }}</a></td>
            </tr>
        @endforeach
    </x-admin.table>
    <x-admin.pagination :paginator="$enquiries" />
</div>
@endsection
