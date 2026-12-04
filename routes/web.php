<?php

use App\Http\Controllers\Admin\AnnouncementController;
use App\Http\Controllers\Admin\CategoryController;
use App\Http\Controllers\Admin\DashboardController;
use App\Http\Controllers\Admin\ListingController;
use App\Http\Controllers\Admin\LoginController;
use App\Http\Controllers\Admin\OtpController;
use App\Http\Controllers\Admin\PendingVillagerController;
use App\Http\Controllers\Admin\RefreshController;
use App\Http\Controllers\Admin\ReportController;
use App\Http\Controllers\Admin\VillageController;
use App\Http\Controllers\Admin\VillagerController;
use App\Http\Controllers\Admin\VillagerManagementController;
use App\Http\Middleware\AuthenticateSuperAdmin;
use Illuminate\Support\Facades\Route;

Route::get('/', [DashboardController::class, 'home'])->name('home');

Route::get('/admin/login', [LoginController::class, 'show'])->name('admin.login');
Route::post('/admin/login', [LoginController::class, 'store'])->middleware('throttle:8,1')->name('admin.login.store');
Route::get('/admin/otp', [OtpController::class, 'show'])->name('admin.otp');
Route::post('/admin/otp', [OtpController::class, 'store'])->middleware('throttle:10,1')->name('admin.otp.store');
Route::post('/admin/otp/resend', [OtpController::class, 'resend'])->middleware('throttle:10,60')->name('admin.otp.resend');
Route::post('/admin/refresh', [RefreshController::class, 'store'])->middleware('throttle:10,1')->name('admin.refresh');
Route::post('/admin/logout', [DashboardController::class, 'destroy'])->name('admin.logout');

Route::middleware(AuthenticateSuperAdmin::class)->group(function (): void {
    Route::get('/admin/dashboard', [DashboardController::class, 'show'])->name('admin.dashboard');
    Route::get('/admin/villages', [VillageController::class, 'index'])->name('admin.villages.index');
    Route::get('/admin/villages/create', [VillageController::class, 'create'])->name('admin.villages.create');
    Route::post('/admin/villages', [VillageController::class, 'store'])->name('admin.villages.store');
    Route::get('/admin/villages/{village}/edit', [VillageController::class, 'edit'])->name('admin.villages.edit');
    Route::put('/admin/villages/{village}', [VillageController::class, 'update'])->name('admin.villages.update');
    Route::post('/admin/villages/{village}/retire', [VillageController::class, 'retire'])->name('admin.villages.retire');
    Route::post('/admin/villages/{village}/enable', [VillageController::class, 'enable'])->name('admin.villages.enable');
    Route::get('/admin/categories', [CategoryController::class, 'index'])->name('admin.categories.index');
    Route::get('/admin/categories/create', [CategoryController::class, 'create'])->name('admin.categories.create');
    Route::post('/admin/categories', [CategoryController::class, 'store'])->name('admin.categories.store');
    Route::get('/admin/categories/{category}/edit', [CategoryController::class, 'edit'])->name('admin.categories.edit');
    Route::put('/admin/categories/{category}', [CategoryController::class, 'update'])->name('admin.categories.update');
    Route::post('/admin/categories/{category}/retire', [CategoryController::class, 'retire'])->name('admin.categories.retire');
    Route::get('/admin/villagers', [VillagerController::class, 'index'])->name('admin.villagers.index');
    Route::get('/admin/villagers/pending', [PendingVillagerController::class, 'index'])->name('admin.villagers.pending');
    Route::get('/admin/listings', [ListingController::class, 'index'])->name('admin.listings.index');
    Route::get('/admin/reports', [ReportController::class, 'index'])->name('admin.reports.index');
    Route::get('/admin/reports/{report}', [ReportController::class, 'show'])->name('admin.reports.show');
    Route::get('/admin/announcements/create', [AnnouncementController::class, 'create'])->name('admin.announcements.create');
    Route::get('/admin/villagers/{villagerProfile}/edit', [VillagerManagementController::class, 'edit'])->name('admin.villagers.edit');
    Route::put('/admin/villagers/{villagerProfile}', [VillagerManagementController::class, 'update'])->name('admin.villagers.update');
    Route::post('/admin/villagers/{villagerProfile}/disable', [VillagerManagementController::class, 'disable'])->name('admin.villagers.disable');
    Route::post('/admin/villagers/{villagerProfile}/enable', [VillagerManagementController::class, 'enable'])->name('admin.villagers.enable');
    Route::delete('/admin/villagers/{villagerProfile}', [VillagerManagementController::class, 'destroy'])->name('admin.villagers.destroy');
    Route::get('/admin/villagers/{villagerProfile}', [PendingVillagerController::class, 'show'])->name('admin.villagers.show');
    Route::post('/admin/villagers/{villagerProfile}/approve', [PendingVillagerController::class, 'approve'])->name('admin.villagers.approve');
    Route::post('/admin/villagers/{villagerProfile}/reject', [PendingVillagerController::class, 'reject'])->name('admin.villagers.reject');
});
