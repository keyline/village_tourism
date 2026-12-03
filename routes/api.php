<?php

use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\VillageController;
use Illuminate\Support\Facades\Route;

Route::get('/v1/villages', [VillageController::class, 'index'])->name('api.v1.villages.index');
Route::get('/v1/categories', [CategoryController::class, 'index'])->name('api.v1.categories.index');
