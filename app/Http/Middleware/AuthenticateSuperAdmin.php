<?php

namespace App\Http\Middleware;

use App\Services\AdminToken;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AuthenticateSuperAdmin
{
    public function __construct(private AdminToken $tokens) {}

    /**
     * Handle an incoming request.
     *
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        $identity = $this->tokens->verify($request->cookie('admin_token'));

        if (! $identity) {
            if ($request->expectsJson()) {
                return response()->json(['message' => 'Please renew your session or sign in again.'], 401);
            }
            if ($request->cookie('admin_refresh') && $request->isMethod('GET')) {
                $request->session()->put('url.intended', $request->getRequestUri());

                return response()->view('admin.resume')->header('Cache-Control', 'no-store');
            }

            return redirect()->route($request->cookie('admin_refresh') ? 'home' : 'admin.login');
        }

        $request->attributes->set('admin_identity', $identity);

        return $next($request);
    }
}
