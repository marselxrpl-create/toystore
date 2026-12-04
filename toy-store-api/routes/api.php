<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\CategoryController;
use App\Http\Controllers\CustomerController;
use App\Http\Controllers\DashboardController;
use App\Http\Controllers\ExpenseController;
use App\Http\Controllers\ProductController;
use App\Http\Controllers\PurchaseController;
use App\Http\Controllers\ReportController;
use App\Http\Controllers\SaleController;
use App\Http\Controllers\StockMovementController;
use App\Http\Controllers\SupplierController;
use App\Http\Controllers\UserController;
use Illuminate\Support\Facades\Route;

Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/dashboard', DashboardController::class);

    // Semua role boleh membaca katalog untuk kebutuhan transaksi.
    Route::get('/products', [ProductController::class, 'index']);
    Route::get('/products/{product}', [ProductController::class, 'show']);
    Route::get('/categories', [CategoryController::class, 'index']);
    Route::get('/customers', [CustomerController::class, 'index']);

    // Penjualan: kasir mencatat transaksi dan melihat riwayat miliknya sendiri.
    Route::get('/sales', [SaleController::class, 'index']);
    Route::get('/sales/{sale}', [SaleController::class, 'show']);
    Route::post('/sales', [SaleController::class, 'store']);
    Route::post('/customers', [CustomerController::class, 'store']);

    // Master data & pembelian hanya untuk admin dan owner.
    Route::middleware('role:owner,admin')->group(function () {
        // Data master hanya bisa diubah oleh admin; owner mode lihat saja.
        Route::middleware('role:admin')->group(function () {
            Route::post('/products', [ProductController::class, 'store']);
            Route::put('/products/{product}', [ProductController::class, 'update']);
            Route::patch('/products/{product}', [ProductController::class, 'update']);
            Route::delete('/products/{product}', [ProductController::class, 'destroy']);

            Route::post('/categories', [CategoryController::class, 'store']);
            Route::put('/categories/{category}', [CategoryController::class, 'update']);
            Route::delete('/categories/{category}', [CategoryController::class, 'destroy']);

            Route::put('/customers/{customer}', [CustomerController::class, 'update']);
            Route::delete('/customers/{customer}', [CustomerController::class, 'destroy']);

            Route::apiResource('suppliers', SupplierController::class)->except(['index', 'show']);

            Route::post('/purchases', [PurchaseController::class, 'store']);
            Route::post('/purchases/{purchase}/confirm', [PurchaseController::class, 'confirm']);

            Route::post('/stock-movements', [StockMovementController::class, 'store']);
        });

        Route::get('/suppliers', [SupplierController::class, 'index']);

        Route::get('/purchases', [PurchaseController::class, 'index']);
        Route::get('/purchases/{purchase}', [PurchaseController::class, 'show']);

        Route::get('/stock-movements', [StockMovementController::class, 'index']);

        Route::get('/reports/sales', [ReportController::class, 'sales']);
        Route::get('/reports/purchases', [ReportController::class, 'purchases']);
        Route::get('/reports/stock', [ReportController::class, 'stock']);
        Route::get('/reports/stock-history', [ReportController::class, 'stockHistory']);
    });

    // Laba/rugi, biaya operasional, dan kelola akun hanya untuk owner.
    Route::middleware('role:owner')->group(function () {
        Route::get('/reports/profit-loss', [ReportController::class, 'profitLoss']);

        Route::get('/expenses', [ExpenseController::class, 'index']);
        Route::post('/expenses', [ExpenseController::class, 'store']);
        Route::delete('/expenses/{expense}', [ExpenseController::class, 'destroy']);

        Route::get('/users', [UserController::class, 'index']);
        Route::post('/users', [UserController::class, 'store']);
        Route::put('/users/{user}', [UserController::class, 'update']);
        Route::delete('/users/{user}', [UserController::class, 'destroy']);
    });
});
