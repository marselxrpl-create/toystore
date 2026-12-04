<?php

namespace App\Http\Controllers;

use App\Http\Requests\SaleRequest;
use App\Http\Resources\SaleResource;
use App\Models\Customer;
use App\Models\Sale;
use App\Services\SaleService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class SaleController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $user = $request->user();
        $perPage = min(max((int) $request->integer('per_page', 20), 1), 100);

        $sales = Sale::query()
            ->with(['items', 'customer', 'user'])
            ->when($user->isKasir(), fn ($query) => $query->where('user_id', $user->id))
            ->when($request->filled('search'), fn ($query) => $query->where('invoice_number', 'like', '%'.$request->string('search').'%'))
            ->when($request->filled('date_from'), fn ($query) => $query->whereDate('sold_at', '>=', $request->date('date_from')))
            ->when($request->filled('date_to'), fn ($query) => $query->whereDate('sold_at', '<=', $request->date('date_to')))
            ->when($request->boolean('today'), fn ($query) => $query->whereDate('sold_at', now()->toDateString()))
            ->latest('sold_at')
            ->paginate($perPage)
            ->withQueryString();

        return SaleResource::collection($sales);
    }

    public function show(Request $request, Sale $sale): JsonResponse
    {
        $user = $request->user();

        if ($user->isKasir() && $sale->user_id !== $user->id) {
            abort(403, 'Anda hanya dapat melihat nota milik sendiri.');
        }

        return response()->json([
            'data' => new SaleResource($sale->load(['items.product', 'customer', 'user'])),
        ]);
    }

    public function store(SaleRequest $request, SaleService $saleService): JsonResponse
    {
        $data = $request->validated();
        $user = $request->user();

        if (empty($data['customer_id']) && $request->filled('customer_name')) {
            $customer = Customer::firstOrCreate(['name' => $data['customer_name']]);
            $data['customer_id'] = $customer->id;
        }

        $sale = $saleService->create($data, $user);

        return response()->json([
            'message' => 'Transaksi berhasil disimpan.',
            'data' => new SaleResource($sale),
        ], 201);
    }
}
