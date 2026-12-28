<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class ProtectMasterEdits
{
    public const MODULES = [
        'villages', 'states', 'districts', 'talukas', 'airports', 'rail-stations', 'headquarters',
        'communities', 'accommodation-types', 'offering-types', 'product-categories',
        'tour-types', 'attraction-types', 'event-types',
    ];

    public function handle(Request $request, Closure $next): Response
    {
        $route = $request->route();
        $module = explode('.', $route->getName() ?? '')[1] ?? '';
        $action = $route->getActionMethod();
        if (! in_array($module, self::MODULES, true) || ! in_array($action, ['edit', 'update', 'disable', 'enable', 'retire'], true)) {
            return $next($request);
        }
        $parameter = array_key_first($route->parameters());
        $record = $parameter === null ? null : $route->parameter($parameter);
        if (! $record instanceof Model) {
            return $next($request);
        }
        if ($request->isMethod('GET')) {
            return $record->status === 'active' ? $next($request)
                : $this->unavailable($request, $module, 'This Master record is inactive. Activate it from the list before editing.');
        }

        return DB::transaction(function () use ($request, $next, $route, $module, $action, $parameter, $record): Response {
            $locked = $record->newQuery()->whereKey($record->getKey())->lockForUpdate()->firstOrFail();
            $route->setParameter($parameter, $locked);
            if ($action === 'update') {
                if ($locked->status !== 'active') {
                    return $this->unavailable($request, $module, 'This record was deactivated while you were editing. Your unsaved entries are shown below. Activate the record before editing.');
                }
                $request->validate(['version' => ['required', 'integer', 'min:1']], [
                    'version.required' => 'This form is outdated. Reload it before saving.',
                ]);
                if ((int) $locked->version !== $request->integer('version')) {
                    $message = 'This record changed after you opened the form. Your entries have been kept. Review the latest saved record before submitting again.';
                    if ($request->expectsJson()) {
                        return response()->json(['message' => $message], 409);
                    }

                    return redirect()->route('admin.'.$module.'.edit', $locked)
                        ->with('error', $message)->withErrors(['conflict' => $message])
                        ->with('master_conflict_key', $locked->getTable().':'.$locked->getKey())
                        ->withInput($request->except(['_token', '_method', 'version']));
                }
                $request->request->remove('version');
                $request->query->remove('version');
            } else {
                abort_if($request->except(['_token', '_method']) !== [], 422);
                $target = $action === 'enable' ? 'active' : ($action === 'retire' ? 'retired' : 'disabled');
                if ($locked->status === $target) {
                    return redirect()->route('admin.'.$module.'.index')->with('status', 'This record is already '.$target.'. No changes were needed.');
                }
            }
            $response = $next($request);
            if ($response->getStatusCode() < 400) {
                $locked->newQuery()->whereKey($locked->getKey())->increment('version');
            }

            return $response;
        }, 3);
    }

    private function unavailable(Request $request, string $module, string $message): Response
    {
        if ($request->expectsJson()) {
            return response()->json(['message' => $message], 409);
        }

        return response()->view('admin.master-conflict', [
            'message' => $message, 'module' => $module,
            'entries' => $request->except(['_token', '_method', 'version']),
            'indexUrl' => route('admin.'.$module.'.index'),
            'admin' => $request->attributes->get('admin_identity')['user'],
        ], 409)->header('Cache-Control', 'no-store');
    }
}
