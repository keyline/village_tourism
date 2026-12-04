<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class ReportController extends Controller
{
    public function index(Request $request): View
    {
        return view('admin.reports.index', [
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function show(Request $request, string $report): View
    {
        $reports = [
            'pending-approvals' => [
                'title' => 'Pending approvals',
                'description' => 'Review the queue for villager registrations and listings.',
                'columns' => ['Item', 'Type', 'Village', 'Submitted', 'Waiting time'],
                'search' => 'Search item or village',
            ],
            'listings-by-category' => [
                'title' => 'Listings by category',
                'description' => 'See listing totals grouped by category.',
                'columns' => ['Category', 'Total listings', 'Pending', 'Approved', 'Rejected'],
                'search' => 'Search category',
            ],
            'event-registrations' => [
                'title' => 'Tourist registrations per event',
                'description' => 'View aggregate RSVP totals received from mobile registrations.',
                'columns' => ['Event', 'Village', 'Event date', 'Registrations'],
                'search' => 'Search event or village',
            ],
            'enquiries-per-villager' => [
                'title' => 'Enquiries per villager',
                'description' => 'View aggregate mobile enquiry totals by villager.',
                'columns' => ['Villager', 'Village', 'Enquiries', 'Latest enquiry'],
                'search' => 'Search villager or village',
            ],
        ];

        abort_unless(isset($reports[$report]), 404);

        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
            'type' => ['nullable', Rule::in(['villagers', 'listings'])],
        ]);

        return view('admin.reports.show', [
            'admin' => $request->attributes->get('admin_identity')['user'],
            'report' => $report,
            'details' => $reports[$report],
            'filters' => $filters,
        ]);
    }
}
