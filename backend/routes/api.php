<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\FacilityCategoryController;
use App\Http\Controllers\Api\FacilityController;
use App\Http\Controllers\Api\LocationController;
use App\Http\Controllers\Api\OrganizationController;
use App\Http\Controllers\Api\OrganizationInvitationController;
use App\Http\Controllers\Api\OrganizationMemberController;
use App\Http\Controllers\Api\ReportAttachmentController;
use App\Http\Controllers\Api\ReportCategoryController;
use App\Http\Controllers\Api\ReportController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;


// ========================================
// PUBLIC ROUTES
// ========================================

// Register
Route::post('/register', [AuthController::class, 'register'])
    ->middleware('throttle:5,1');

// Login
Route::post('/login', [AuthController::class, 'login'])
    ->middleware('throttle:5,1');


// ========================================
// AUTHENTICATED ROUTES
// ========================================

Route::middleware('auth:sanctum')->group(function () {

    // ========================================
    // USER
    // ========================================

    // Informasi user yang sedang login
    Route::get('/user', function (Request $request) {
        return response()->json([
            'data' => $request->user(),
        ]);
    });


    // ========================================
    // ORGANIZATION
    // ========================================

    // Daftar organisasi pengguna
    Route::get(
        '/organizations',
        [OrganizationController::class, 'index']
    );

    // Membuat organisasi baru
    Route::post(
        '/organizations',
        [OrganizationController::class, 'store']
    );

    // Detail organisasi
    Route::get(
        '/organizations/{organization}',
        [OrganizationController::class, 'show']
    );


    // ========================================
    // ORGANIZATION MEMBERS
    // ========================================

    // Daftar anggota organisasi
    Route::get(
        '/organizations/{organization}/members',
        [OrganizationMemberController::class, 'index']
    );

    // Mengubah peran anggota
    Route::patch(
        '/organizations/{organization}/members/{member}',
        [OrganizationMemberController::class, 'update']
    );

    // Mengaktifkan atau menonaktifkan anggota
    Route::patch(
        '/organizations/{organization}/members/{member}/status',
        [OrganizationMemberController::class, 'updateStatus']
    );


    // ========================================
    // ORGANIZATION INVITATIONS
    // ========================================

    // Membuat kode undangan organisasi
    Route::post(
        '/organizations/{organization}/invitations',
        [OrganizationInvitationController::class, 'store']
    );

    // Daftar undangan organisasi
    Route::get(
        '/organizations/{organization}/invitations',
        [OrganizationInvitationController::class, 'index']
    );

    // Mencabut undangan organisasi
    Route::delete(
        '/organizations/{organization}/invitations/{invitation}',
        [OrganizationInvitationController::class, 'revoke']
    );

    // Bergabung ke organisasi menggunakan kode undangan
    Route::post(
        '/organization-invitations/join',
        [OrganizationInvitationController::class, 'join']
    );


    // ========================================
    // ORGANIZATION LOCATIONS
    // ========================================

    // Daftar lokasi organisasi
    Route::get(
        '/organizations/{organization}/locations',
        [LocationController::class, 'index']
    );

    // Membuat lokasi
    Route::post(
        '/organizations/{organization}/locations',
        [LocationController::class, 'store']
    );

    // Memperbarui lokasi
    Route::patch(
        '/organizations/{organization}/locations/{location}',
        [LocationController::class, 'update']
    );

    // Mengaktifkan atau menonaktifkan lokasi
    Route::patch(
        '/organizations/{organization}/locations/{location}/status',
        [LocationController::class, 'updateStatus']
    );


    // ========================================
    // FACILITY CATEGORIES
    // ========================================

    // Daftar kategori fasilitas
    Route::get(
        '/organizations/{organization}/facility-categories',
        [FacilityCategoryController::class, 'index']
    );

    // Membuat kategori fasilitas
    Route::post(
        '/organizations/{organization}/facility-categories',
        [FacilityCategoryController::class, 'store']
    );

    // Memperbarui kategori fasilitas
    Route::patch(
        '/organizations/{organization}/facility-categories/{category}',
        [FacilityCategoryController::class, 'update']
    );

    // Mengaktifkan atau menonaktifkan kategori fasilitas
    Route::patch(
        '/organizations/{organization}/facility-categories/{category}/status',
        [FacilityCategoryController::class, 'updateStatus']
    );


    // ========================================
    // FACILITIES
    // ========================================

    // Daftar fasilitas
    Route::get(
        '/organizations/{organization}/facilities',
        [FacilityController::class, 'index']
    );

    // Membuat fasilitas
    Route::post(
        '/organizations/{organization}/facilities',
        [FacilityController::class, 'store']
    );

    // Memperbarui fasilitas
    Route::patch(
        '/organizations/{organization}/facilities/{facility}',
        [FacilityController::class, 'update']
    );

    // Mengaktifkan atau menonaktifkan fasilitas
    Route::patch(
        '/organizations/{organization}/facilities/{facility}/status',
        [FacilityController::class, 'updateStatus']
    );


    // ========================================
    // REPORT CATEGORY
    // ========================================

    // Daftar kategori laporan
    Route::get(
        '/organizations/{organization}/report-categories',
        [ReportCategoryController::class, 'index']
    );

    // Membuat kategori laporan
    Route::post(
        '/organizations/{organization}/report-categories',
        [ReportCategoryController::class, 'store']
    );

    // Memperbarui kategori laporan
    Route::patch(
        '/organizations/{organization}/report-categories/{category}',
        [ReportCategoryController::class, 'update']
    );

    // Mengaktifkan atau menonaktifkan kategori laporan
    Route::patch(
        '/organizations/{organization}/report-categories/{category}/status',
        [ReportCategoryController::class, 'updateStatus']
    );


    // ========================================
    // REPORT
    // ========================================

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


    // ========================================
    // REPORT ATTACHMENT
    // ========================================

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


    // ========================================
    // AUTHENTICATION
    // ========================================

    // Logout
    Route::post(
        '/logout',
        [AuthController::class, 'logout']
    );
});
