<?php

use App\Http\Middleware\SecurityHeaders;
use App\Services\ContentModules;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->prepend(SecurityHeaders::class);
        $middleware->trimStrings(except: ['phone', 'contact_number', 'contact_numbers.*']);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->render(function (HttpExceptionInterface $exception, Request $request): ?Response {
            $module = explode('.', $request->route()?->getName() ?? '')[1] ?? null;
            if ($exception->getStatusCode() !== 409 || $request->expectsJson()
                || ! $request->routeIs('admin.*') || ! in_array($module, array_keys(ContentModules::MODELS), true)
                || $request->route()->parameters() === []) {
                return null;
            }

            return response()->view('admin.action-conflict', [
                'message' => $exception->getMessage() ?: 'This listing has changed. Review its latest details before trying again.',
                'detailsUrl' => route('admin.'.$module.'.show', $request->route()->parameters()),
                'editUrl' => route('admin.'.$module.'.edit', $request->route()->parameters()),
            ], 409)->header('Cache-Control', 'no-store');
        });
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
