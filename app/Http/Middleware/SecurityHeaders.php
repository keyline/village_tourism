<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SecurityHeaders
{
    private const CONTENT_SECURITY_POLICY = "frame-ancestors 'none'; object-src 'none'; base-uri 'self'";

    private const REPORT_ONLY_POLICY = "default-src 'self'; "
        ."script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; "
        ."img-src 'self' data: blob: https://i.ytimg.com; font-src 'self' data:; "
        ."connect-src 'self'; frame-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'";

    /** @param Closure(Request): Response $next */
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);

        $response->headers->set('X-Frame-Options', 'DENY');
        $response->headers->set('X-Content-Type-Options', 'nosniff');
        $response->headers->set('Referrer-Policy', 'strict-origin-when-cross-origin');
        $response->headers->set('Content-Security-Policy', self::CONTENT_SECURITY_POLICY);

        if (str_contains($response->headers->get('Content-Type', ''), 'text/html')) {
            $policy = self::REPORT_ONLY_POLICY;
            if ($request->routeIs('admin.*.create', 'admin.*.edit')) {
                $policy = str_replace([
                    "script-src 'self' 'unsafe-inline'", "style-src 'self' 'unsafe-inline'",
                    "img-src 'self' data: blob: https://i.ytimg.com", "font-src 'self' data:",
                    "connect-src 'self'", "frame-src 'self'",
                ], [
                    "script-src 'self' 'unsafe-inline' https://maps.googleapis.com https://maps.gstatic.com",
                    "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com",
                    "img-src 'self' data: blob: https://i.ytimg.com https://*.googleapis.com https://*.gstatic.com https://*.google.com https://*.googleusercontent.com",
                    "font-src 'self' data: https://fonts.gstatic.com",
                    "connect-src 'self' https://*.googleapis.com https://*.gstatic.com https://*.google.com",
                    "frame-src 'self' https://*.google.com; worker-src blob:",
                ], $policy);
            }
            $response->headers->set('Content-Security-Policy-Report-Only', $policy);
        }

        if ($request->is('/', 'admin', 'admin/*')) {
            $response->headers->set('Cache-Control', 'no-store, private');
        }

        if (app()->isProduction() && $request->isSecure()) {
            $response->headers->set('Strict-Transport-Security', 'max-age=86400');
        }

        return $response;
    }
}
