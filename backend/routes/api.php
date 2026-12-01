<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\ManifestController;

Route::prefix('v1')->group(function () {
    Route::get('/manifest', [ManifestController::class, 'index']);
    Route::post('/admin/publish-cdn', [ManifestController::class, 'publishToCdn'])
        ->middleware('auth:sanctum');
});
