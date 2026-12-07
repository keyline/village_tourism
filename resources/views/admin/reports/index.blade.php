@extends('admin.layout')
@section('title', 'Reports')
@section('section-key', 'reports')
@section('section-title', 'Reports')
@section('content')
<x-admin.page-heading>
    <h1>Reports</h1><p class="muted">Choose a report to view its layout and filters.</p>
</x-admin.page-heading>
<div class="report-grid">
    <a class="report-card" href="{{ route('admin.reports.show', 'pending-approvals') }}"><span class="report-card-icon"><svg class="icon" aria-hidden="true"><use href="#i-users"/></svg></span><strong>Pending approvals</strong><span>Villager and listing review queues</span><span class="report-card-link">Open report →</span></a>
    <a class="report-card" href="{{ route('admin.reports.show', 'listings-by-category') }}"><span class="report-card-icon"><svg class="icon" aria-hidden="true"><use href="#i-layers"/></svg></span><strong>Listings by category</strong><span>Category totals and approval breakdown</span><span class="report-card-link">Open report →</span></a>
    <a class="report-card" href="{{ route('admin.reports.show', 'event-registrations') }}"><span class="report-card-icon"><svg class="icon" aria-hidden="true"><use href="#i-chart"/></svg></span><strong>Tourist registrations per event</strong><span>Aggregate mobile RSVP activity</span><span class="report-card-link">Open report →</span></a>
    <a class="report-card" href="{{ route('admin.reports.show', 'enquiries-per-villager') }}"><span class="report-card-icon"><svg class="icon" aria-hidden="true"><use href="#i-megaphone"/></svg></span><strong>Enquiries per villager</strong><span>Aggregate mobile enquiry activity</span><span class="report-card-link">Open report →</span></a>
</div>
<style>.report-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}.report-card{display:grid;justify-items:start;gap:10px;min-height:180px;padding:24px;border:1px solid #e7ebe3;border-radius:14px;background:#fff;box-shadow:0 5px 18px #193d2610;color:#24382f;text-decoration:none}.report-card:hover,.report-card:focus-visible{border-color:#86a98b}.report-card-icon{display:grid;place-items:center;width:38px;height:38px;border-radius:10px;background:#edf5ea;color:#315b48}.report-card>strong{font-size:16px}.report-card>span:not(.report-card-icon){font-size:12px;color:#738577}.report-card .report-card-link{align-self:end;color:#285b3c!important;font-weight:700}@media(max-width:700px){.report-grid{grid-template-columns:1fr}}</style>
@endsection
