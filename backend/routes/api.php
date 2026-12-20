<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ReportAttachmentController;
use App\Http\Controllers\Api\ReportController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::post('/register', [AuthController::class, 'register'])
    ->middleware('throttle:5,1');

Route::post('/login', [AuthController::class, 'login'])
    ->middleware('throttle:5,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/user', function (Request $request) {
        return response()->json([
            'data' => $request->user(),
        ]);
    });

    // Daftar laporan dalam organisasi
    Route::get(
        '/organizations/{organization}/reports',
        [ReportController::class, 'index']
    );

    // Detail laporan dalam organisasi
    Route::get(
        '/organizations/{organization}/reports/{report}',
        [ReportController::class, 'show']
    );

    // Membuat laporan dalam organisasi
    Route::post(
        '/organizations/{organization}/reports',
        [ReportController::class, 'store']
    );

    // Upload lampiran laporan
    Route::post(
        '/organizations/{organization}/reports/{report}/attachments',
        [ReportAttachmentController::class, 'store']
    );

    // Download lampiran laporan
    Route::get(
        '/organizations/{organization}/reports/{report}/attachments/{attachment}',
        [ReportAttachmentController::class, 'show']
    );

    // Logout
    Route::post('/logout', [AuthController::class, 'logout']);
});
