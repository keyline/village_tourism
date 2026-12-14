<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppContactSetting;
use App\Models\User;
use App\Rules\PhoneNumber;
use App\Services\AdminToken;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\View\View;

class AppContactSettingController extends Controller
{
    public function edit(Request $request): View
    {
        return view('admin.app-contact-settings.edit', [
            'contact' => AppContactSetting::query()->find(1) ?? new AppContactSetting,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function update(Request $request, AdminToken $tokens): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['name', 'email', 'phone']) !== [], 422, 'Unexpected contact fields.');
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'email' => ['nullable', 'email', 'max:255'],
            'phone' => ['nullable', 'string', 'max:30', new PhoneNumber],
        ]);
        DB::transaction(function () use ($request, $tokens, $data): void {
            $admin = User::query()->lockForUpdate()->findOrFail($request->attributes->get('admin_identity')['user']->id);
            $verified = $tokens->verify($request->cookie('admin_token'));
            abort_unless($verified && $verified['user']->id === $admin->id, 403, 'Please sign in again.');
            $contact = AppContactSetting::query()->lockForUpdate()->find(1) ?? new AppContactSetting;
            $contact->fill($data)->forceFill(['id' => 1, 'updated_by' => $admin->id])->save();
            Log::info('Public support contacts updated.', ['admin_id' => $admin->id]);
        }, 3);

        return redirect()->route('admin.app-contact-settings.edit')->with('status', 'Public contact details saved.');
    }
}
