<?php

use App\Http\Controllers\Admin\DashboardController;
use App\Http\Controllers\Admin\LoginController;
use App\Http\Controllers\Admin\OtpController;
use App\Http\Controllers\Admin\RefreshController;
use App\Http\Middleware\AuthenticateSuperAdmin;
use App\Services\AdminToken;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::get('/', function (Request $request, AdminToken $tokens) {
    $identity = $tokens->verify($request->cookie('admin_token'));

    if ($identity) {
        return view('admin.dashboard', ['admin' => $identity['user']]);
    }

    return $request->cookie('admin_refresh') ? view('admin.resume') : view('admin.login-scenic');
})->name('home');

Route::get('/admin/login', [LoginController::class, 'show'])->name('admin.login');
Route::post('/admin/login', [LoginController::class, 'store'])->middleware('throttle:8,1')->name('admin.login.store');
Route::get('/admin/otp', [OtpController::class, 'show'])->name('admin.otp');
Route::post('/admin/otp', [OtpController::class, 'store'])->middleware('throttle:10,1')->name('admin.otp.store');
Route::post('/admin/otp/resend', [OtpController::class, 'resend'])->middleware('throttle:10,60')->name('admin.otp.resend');
Route::post('/admin/refresh', [RefreshController::class, 'store'])->middleware('throttle:10,1')->name('admin.refresh');
Route::post('/admin/logout', [DashboardController::class, 'destroy'])->name('admin.logout');

Route::middleware(AuthenticateSuperAdmin::class)->group(function (): void {
    Route::get('/admin/dashboard', [DashboardController::class, 'show'])->name('admin.dashboard');
});
