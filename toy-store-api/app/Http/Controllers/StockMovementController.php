<?php

namespace App\Http\Controllers;

use App\Http\Requests\StockMovementRequest;
use App\Http\Resources\StockMovementResource;
use App\Models\StockMovement;
use App\Services\StockService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class StockMovementController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $perPage = min(max((int) $request->integer('per_page', 25), 1), 100);

        $movements = StockMovement::query()
            ->with(['product', 'user'])
            ->when($request->filled('product_id'), fn ($query) => $query->where('product_id', $request->integer('product_id')))
            ->when($request->filled('type'), fn ($query) => $query->where('type', $request->string('type')))
            ->when(
                $request->filled('reason'),
                fn ($query) => $query->where('reason', 'like', '%'.$request->string('reason').'%'),
            )
            ->when($request->filled('date_from'), fn ($query) => $query->whereDate('created_at', '>=', $request->date('date_from')))
            ->when($request->filled('date_to'), fn ($query) => $query->whereDate('created_at', '<=', $request->date('date_to')))
            ->latest()
            ->paginate($perPage)
            ->withQueryString();

        return StockMovementResource::collection($movements);
    }

    public function store(StockMovementRequest $request, StockService $stockService): JsonResponse
    {
        $movement = $stockService->record($request->validated(), $request->user());

        return response()->json([
            'message' => 'Pergerakan stok berhasil dicatat.',
            'data' => new StockMovementResource($movement),
        ], 201);
    }
}
