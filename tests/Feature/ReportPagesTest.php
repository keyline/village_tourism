<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class ReportPagesTest extends TestCase
{
    public function test_report_pages_are_not_available(): void
    {
        $this->assertFalse(Route::has('admin.reports.index'));
        $this->assertFalse(Route::has('admin.reports.show'));

        $this->get('/admin/reports')->assertNotFound();
        $this->get('/admin/reports/pending-approvals')->assertNotFound();
    }
}
