<?php

namespace App\Http\Controllers;

use App\Http\Requests\PurchaseRequest;
use App\Http\Resources\PurchaseResource;
use App\Models\Purchase;
use App\Services\PurchaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class PurchaseController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $perPage = min(max((int) $request->integer('per_page', 20), 1), 100);

        $purchases = Purchase::query()
            ->with(['items', 'supplier', 'user'])
            ->when($request->filled('search'), fn ($query) => $query->where('invoice_number', 'like', '%'.$request->string('search').'%'))
            ->when($request->filled('status'), fn ($query) => $query->where('status', $request->string('status')))
            ->when($request->filled('supplier_id'), fn ($query) => $query->where('supplier_id', $request->integer('supplier_id')))
            ->when($request->filled('date_from'), fn ($query) => $query->whereDate('created_at', '>=', $request->date('date_from')))
            ->when($request->filled('date_to'), fn ($query) => $query->whereDate('created_at', '<=', $request->date('date_to')))
            ->latest()
            ->paginate($perPage)
            ->withQueryString();

        return PurchaseResource::collection($purchases);
    }

    public function show(Purchase $purchase): JsonResponse
    {
        return response()->json([
            'data' => new PurchaseResource($purchase->load(['items.product', 'supplier', 'user'])),
        ]);
    }

    public function store(PurchaseRequest $request, PurchaseService $purchaseService): JsonResponse
    {
        $purchase = $purchaseService->create($request->validated(), $request->user());

        return response()->json([
            'message' => 'Pembelian disimpan sebagai draft. Stok belum bertambah.',
            'data' => new PurchaseResource($purchase),
        ], 201);
    }

    public function confirm(Request $request, Purchase $purchase, PurchaseService $purchaseService): JsonResponse
    {
        $purchase = $purchaseService->confirm($purchase, $request->user());

        return response()->json([
            'message' => 'Pembelian dikonfirmasi. Stok produk sudah bertambah.',
            'data' => new PurchaseResource($purchase),
        ]);
    }
}
