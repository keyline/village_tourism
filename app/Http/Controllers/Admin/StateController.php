<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\State;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\View\View;

class StateController extends Controller
{
    public function index(Request $request): View
    {
        return view('admin.states.index', [
            'states' => State::query()->orderBy('name')->get(),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function disable(Request $request, State $state): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        $updated = State::query()->whereKey($state->id)->where('status', 'active')->update([
            'status' => 'disabled', 'disabled_at' => now(), 'disabled_by' => $adminId,
        ]);
        abort_if($updated === 0, 409);
        Log::info('State disabled.', ['state_id' => $state->id, 'admin_id' => $adminId]);

        return redirect()->route('admin.states.index')->with('status', 'State disabled.');
    }

    public function enable(Request $request, State $state): RedirectResponse
    {
        abort_if($request->except(['_token', '_method']) !== [], 422);
        $updated = State::query()->whereKey($state->id)->where('status', 'disabled')->update([
            'status' => 'active', 'disabled_at' => null, 'disabled_by' => null,
        ]);
        abort_if($updated === 0, 409);
        Log::info('State enabled.', ['state_id' => $state->id, 'admin_id' => $request->attributes->get('admin_identity')['user']->id]);

        return redirect()->route('admin.states.index')->with('status', 'State enabled.');
    }
}
