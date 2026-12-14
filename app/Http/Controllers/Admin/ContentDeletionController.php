<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\AdminToken;
use App\Services\ContentModules;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class ContentDeletionController extends Controller
{
    public function destroy(Request $request, string $module, int $content, ContentModules $modules, AdminToken $tokens): RedirectResponse
    {
        abort_if(array_diff(array_keys($request->except('_token', '_method')), ['version']) !== [], 422, 'Unexpected deletion fields.');
        $data = $request->validate(['version' => ['required', 'integer', 'min:1']]);
        $class = $modules->model($module);
        $adminId = $request->attributes->get('admin_identity')['user']->id;
        DB::transaction(function () use ($request, $class, $content, $module, $adminId, $data, $tokens): void {
            $record = $class::query()->whereKey($content)->lockForUpdate()->firstOrFail();
            $admin = User::query()->whereKey($adminId)->lockForUpdate()->firstOrFail();
            $identity = $tokens->verify($request->cookie('admin_token'));
            abort_unless($identity && $identity['user']->id === $admin->id, 403, 'Please sign in again.');
            abort_unless($record->version === (int) $data['version'], 409, 'This listing has changed. Reload it before deleting.');
            $record->delete();
            Log::info('Listing soft deleted by admin.', [
                'module' => $module, 'content_id' => $content, 'admin_id' => $adminId,
                'version' => $record->version, 'status' => $record->status, 'deleted_at' => $record->deleted_at->toIso8601String(),
            ]);
        }, 3);

        return redirect()->route('admin.'.$module.'.index')->with('status', 'Listing deleted. Its data and photos have been kept.');
    }
}
