<?php

use App\Http\Controllers\Api\V1\AppBannerController;
use App\Http\Controllers\Api\V1\AppUpdateSettingController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\ListingLocationController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\PushDeviceController;
use App\Http\Controllers\Api\V1\StateController;
use App\Http\Controllers\Api\V1\TouristAuthController;
use App\Http\Controllers\Api\V1\TouristEnquiryController;
use App\Http\Controllers\Api\V1\TouristListingController;
use App\Http\Controllers\Api\V1\VillageController;
use App\Http\Controllers\Api\V1\VillagerAnnouncementController;
use App\Http\Controllers\Api\V1\VillagerApplicationController;
use App\Http\Controllers\Api\V1\VillagerContentController;
use App\Http\Controllers\Api\V1\VillagerEnquiryController;
use App\Http\Controllers\Api\V1\VillagerListingController;
use App\Http\Controllers\Api\V1\VillagerLocationController;
use App\Http\Controllers\Api\V1\VillagerOtpController;
use App\Http\Controllers\Api\V1\VillagerRegistrationOptionsController;
use App\Http\Middleware\AuthenticateTourist;
use App\Http\Middleware\AuthenticateVillager;
use Illuminate\Support\Facades\Route;

Route::get('/v1/app-settings/app-updates', [AppUpdateSettingController::class, 'show'])->middleware('throttle:120,1')->name('api.v1.app-update-settings.show');
Route::get('/v1/app-settings/banners', [AppBannerController::class, 'index'])->middleware('throttle:120,1')->name('api.v1.app-banners.index');
Route::get('/v1/app-settings/banners/{appBanner}/image', [AppBannerController::class, 'image'])->whereNumber('appBanner')->name('api.v1.app-banners.image');

Route::get('/v1/registration-locations', [VillagerLocationController::class, 'index'])->name('api.v1.registration-locations');

Route::get('/v1/villages', [VillageController::class, 'index'])->name('api.v1.villages.index');
Route::get('/v1/categories', [CategoryController::class, 'index'])->name('api.v1.categories.index');

Route::get('/v1/states', [StateController::class, 'index'])->name('api.v1.states.index');

Route::prefix('v1/villager')->name('api.v1.villager.')->group(function (): void {
    Route::post('/otp', [VillagerOtpController::class, 'store'])->middleware('throttle:10,1')->name('otp');
    Route::post('/otp/verify', [VillagerOtpController::class, 'verify'])->middleware('throttle:20,1')->name('otp.verify');
    Route::middleware(AuthenticateVillager::class)->group(function (): void {
        Route::put('/push-device', [PushDeviceController::class, 'store'])->middleware('throttle:30,1')->name('push-device.store');
        Route::delete('/push-device', [PushDeviceController::class, 'destroy'])->middleware('throttle:30,1')->name('push-device.destroy');
        Route::get('/notifications', [NotificationController::class, 'index'])->name('notifications.index');
        Route::post('/notifications/read-all', [NotificationController::class, 'readAll'])->middleware('throttle:30,1')->name('notifications.read-all');
        Route::post('/notifications/{notification}/read', [NotificationController::class, 'read'])->whereUuid('notification')->middleware('throttle:60,1')->name('notifications.read');
        Route::get('/enquiries', [VillagerEnquiryController::class, 'index'])->name('enquiries.index');
        Route::get('/enquiries/{enquiry}', [VillagerEnquiryController::class, 'show'])->whereNumber('enquiry')->name('enquiries.show');
        Route::post('/enquiries/{enquiry}/reply', [VillagerEnquiryController::class, 'reply'])->whereNumber('enquiry')->middleware('throttle:10,1,villager-enquiry-replies')->name('enquiries.reply');
        Route::get('/registration-options', [VillagerRegistrationOptionsController::class, 'index'])->name('registration-options');
        Route::get('/me', [VillagerApplicationController::class, 'show'])->name('me');
        Route::get('/announcements', VillagerAnnouncementController::class)->name('announcements.index');
        Route::post('/application', [VillagerApplicationController::class, 'store'])->middleware('throttle:10,1')->name('application');
        Route::delete('/session', [VillagerApplicationController::class, 'destroy'])->name('logout');
        Route::get('/content-location/map', [ListingLocationController::class, 'image'])->middleware('throttle:60,1')->name('content-location.map');
        Route::get('/content-location/center', [ListingLocationController::class, 'center'])->middleware('throttle:20,1')->name('content-location.center');
        Route::get('/content/modules', [VillagerContentController::class, 'modules'])->name('content.modules');
        Route::get('/content/{module}/options', [VillagerContentController::class, 'options'])->name('content.options');
        Route::get('/content/{module}', [VillagerContentController::class, 'index'])->name('content.index');
        Route::post('/content/{module}', [VillagerContentController::class, 'store'])->middleware('throttle:30,1')->name('content.store');
        Route::get('/content/{module}/{content}', [VillagerContentController::class, 'show'])->whereNumber('content')->name('content.show');
        Route::match(['POST', 'PUT'], '/content/{module}/{content}', [VillagerContentController::class, 'update'])->whereNumber('content')->middleware('throttle:30,1')->name('content.update');
        Route::post('/content/{module}/{content}/deactivate', [VillagerContentController::class, 'deactivate'])->whereNumber('content')->middleware('throttle:30,1')->name('content.deactivate');
        Route::post('/content/{module}/{content}/reactivate', [VillagerContentController::class, 'reactivate'])->whereNumber('content')->middleware('throttle:30,1')->name('content.reactivate');
        Route::get('/content/{module}/{content}/photos/{photo}', [VillagerContentController::class, 'photo'])->whereNumber(['content', 'photo'])->name('content.photo');
        Route::get('/listings', [VillagerListingController::class, 'index'])->name('listings.index');
        Route::get('/listings/{listing}', [VillagerListingController::class, 'show'])->whereNumber('listing')->name('listings.show');
        Route::post('/listings', [VillagerListingController::class, 'store'])->middleware('throttle:30,1')->name('listings.store');
        Route::put('/listings/{listing}', [VillagerListingController::class, 'update'])->whereNumber('listing')->middleware('throttle:30,1')->name('listings.update');
        Route::post('/listings/{listing}/deactivate', [VillagerListingController::class, 'deactivate'])->whereNumber('listing')->middleware('throttle:30,1')->name('listings.deactivate');
        Route::post('/listings/{listing}/reactivate', [VillagerListingController::class, 'reactivate'])->whereNumber('listing')->middleware('throttle:30,1')->name('listings.reactivate');
        Route::post('/listings/{listing}/retire', [VillagerListingController::class, 'deactivate'])->whereNumber('listing')->middleware('throttle:30,1')->name('listings.retire');
    });
});

Route::prefix('v1/tourist')->name('api.v1.tourist.')->group(function (): void {
    Route::get('/listings', [TouristListingController::class, 'index'])->middleware('throttle:120,1')->name('listings.index');
    Route::get('/listings/{module}/{content}', [TouristListingController::class, 'show'])->whereNumber('content')->middleware('throttle:120,1')->name('listings.show');
    Route::get('/listings/{module}/{content}/photos/{photo}', [TouristListingController::class, 'photo'])->whereNumber(['content', 'photo'])->name('listings.photo');
    Route::post('/otp', [TouristAuthController::class, 'requestCode'])->middleware('throttle:10,1,tourist-otp')->name('otp');
    Route::post('/otp/verify', [TouristAuthController::class, 'verify'])->middleware('throttle:20,1,tourist-otp-verify')->name('otp.verify');
    Route::middleware(AuthenticateTourist::class)->group(function (): void {
        Route::put('/push-device', [PushDeviceController::class, 'store'])->middleware('throttle:30,1')->name('push-device.store');
        Route::delete('/push-device', [PushDeviceController::class, 'destroy'])->middleware('throttle:30,1')->name('push-device.destroy');
        Route::get('/notifications', [NotificationController::class, 'index'])->name('notifications.index');
        Route::post('/notifications/read-all', [NotificationController::class, 'readAll'])->middleware('throttle:30,1')->name('notifications.read-all');
        Route::post('/notifications/{notification}/read', [NotificationController::class, 'read'])->whereUuid('notification')->middleware('throttle:60,1')->name('notifications.read');
        Route::get('/enquiries', [TouristEnquiryController::class, 'index'])->name('enquiries.index');
        Route::get('/enquiries/{enquiry}', [TouristEnquiryController::class, 'show'])->whereNumber('enquiry')->name('enquiries.show');
        Route::post('/listings/{module}/{content}/enquiries', [TouristEnquiryController::class, 'store'])->whereNumber('content')->middleware('throttle:10,1,tourist-enquiries')->name('enquiries.store');
        Route::get('/me', [TouristAuthController::class, 'show'])->name('me');
        Route::put('/me', [TouristAuthController::class, 'update'])->middleware('throttle:20,1')->name('profile.update');
        Route::delete('/session', [TouristAuthController::class, 'destroy'])->name('logout');
    });
});
