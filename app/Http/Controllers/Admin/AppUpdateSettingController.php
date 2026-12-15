<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppUpdateSetting;
use App\Models\User;
use App\Services\AdminToken;
use Closure;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class AppUpdateSettingController extends Controller
{
    public function edit(Request $request): View
    {
        return view('admin.app-update-settings.edit', [
            'settings' => AppUpdateSetting::query()->find(1) ?? new AppUpdateSetting,
            'admin' => $request->attributes->get('admin_identity')['user'],
        ]);
    }

    public function update(Request $request, AdminToken $tokens): RedirectResponse
    {
        $fields = ['android_minimum_version', 'ios_minimum_version', 'android_store_url', 'ios_store_url'];
        abort_if(array_diff(array_keys($request->except('_token', '_method')), [...$fields, 'revision']) !== [], 422, 'Unexpected app update fields.');
        $rules = ['revision' => ['required', 'integer', 'min:0', 'max:4294967294']];
        foreach (['android', 'ios'] as $platform) {
            $rules[$platform.'_minimum_version'] = ['present', 'nullable', 'string', 'max:17', 'regex:/^(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})$/D'];
            $rules[$platform.'_store_url'] = [
                'bail', 'present', 'nullable', 'required_with:'.$platform.'_minimum_version', 'string', 'max:2048', 'url:https',
                function (string $attribute, mixed $value, Closure $fail) use ($platform): void {
                    $parts = parse_url($value);
                    $valid = $parts !== false && ($parts['scheme'] ?? '') === 'https'
                        && ! isset($parts['user']) && ! isset($parts['pass'])
                        && ! isset($parts['port']) && ! isset($parts['fragment']);
                    if ($platform === 'android') {
                        parse_str($parts['query'] ?? '', $query);
                        $valid = $valid && ($parts['host'] ?? '') === 'play.google.com'
                            && ($parts['path'] ?? '') === '/store/apps/details'
                            && is_string($query['id'] ?? null)
                            && preg_match('/^[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*)+$/iD', $query['id']) === 1;
                    } else {
                        $valid = $valid && ($parts['host'] ?? '') === 'apps.apple.com'
                            && preg_match('~^/(?:[a-z]{2}/)?app/(?:[^/]+/)?id[1-9][0-9]*/?$~D', $parts['path'] ?? '') === 1;
                    }
                    if (! $valid) {
                        $fail('Enter a valid '.($platform === 'android' ? 'Google Play' : 'App Store').' app link.');
                    }
                },
            ];
        }
        $data = $request->validate($rules, [
            '*.regex' => 'Use a numeric version such as 1.2.3, without leading zeroes.',
        ]);
        DB::transaction(function () use ($request, $tokens, $data, $fields): void {
            $admin = User::query()->lockForUpdate()->findOrFail($request->attributes->get('admin_identity')['user']->id);
            $verified = $tokens->verify($request->cookie('admin_token'));
            abort_unless($verified && $verified['user']->id === $admin->id, 403, 'Please sign in again.');
            $settings = AppUpdateSetting::query()->lockForUpdate()->find(1) ?? new AppUpdateSetting;
            if ((int) $data['revision'] !== $settings->revision) {
                throw ValidationException::withMessages(['revision' => 'These settings changed in another tab. Reload this page before saving.']);
            }
            $before = $settings->only($fields);
            $settings->fill(array_intersect_key($data, array_flip($fields)))
                ->forceFill(['id' => 1, 'updated_by' => $admin->id, 'revision' => $settings->revision + 1])->save();
            Log::info('App minimum versions updated.', [
                'admin_id' => $admin->id, 'revision' => $settings->revision,
                'before' => $before, 'after' => $settings->only($fields),
            ]);
        }, 3);

        return redirect()->route('admin.app-update-settings.edit')->with('status', 'App update settings saved.');
    }
}
