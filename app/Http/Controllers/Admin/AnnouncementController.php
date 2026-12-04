<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\View\View;

class AnnouncementController extends Controller
{
    public function create(Request $request): View
    {
        return view('admin.announcements.create', [
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }
}
