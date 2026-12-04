<?php

namespace App\Http\Controllers;

use App\Http\Controllers\Concerns\ResolvesReportPeriod;
use App\Models\Product;
use App\Models\Purchase;
use App\Models\Sale;
use App\Models\StockMovement;
use App\Services\ReportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ReportController extends Controller
{
    use ResolvesReportPeriod;

    public function profitLoss(Request $request, ReportService $reportService): JsonResponse
    {
        [$from, $to] = $this->resolvePeriod($request);

        return response()->json([
            'data' => $reportService->profitLoss($from, $to),
        ]);
    }

    public function sales(Request $request): JsonResponse
    {
        [$from, $to] = $this->resolvePeriod($request);

        $base = fn () => Sale::query()
            ->where('status', Sale::STATUS_COMPLETED)
            ->whereBetween('sold_at', [$from, $to]);

        $transactions = (int) $base()->count();
        $gross = (float) $base()->sum('subtotal');
        $discount = (float) $base()->sum('discount');
        $net = (float) $base()->sum('total');

        $daily = DB::table('sales')
            ->selectRaw('DATE(sold_at) as date, COUNT(*) as transactions, SUM(total) as total')
            ->where('status', Sale::STATUS_COMPLETED)
            ->whereBetween('sold_at', [$from, $to])
            ->groupByRaw('DATE(sold_at)')
            ->orderBy('date')
            ->get()
            ->map(fn ($row) => [
                'date' => (string) $row->date,
                'transactions' => (int) $row->transactions,
                'total' => (float) $row->total,
            ])
            ->all();

        $byMethod = DB::table('sales')
            ->selectRaw('payment_method, COUNT(*) as transactions, SUM(total) as total')
            ->where('status', Sale::STATUS_COMPLETED)
            ->whereBetween('sold_at', [$from, $to])
            ->groupBy('payment_method')
            ->get()
            ->map(fn ($row) => [
                'payment_method' => $row->payment_method,
                'transactions' => (int) $row->transactions,
                'total' => (float) $row->total,
            ])
            ->all();

        $topProducts = DB::table('sale_items')
            ->join('sales', 'sales.id', '=', 'sale_items.sale_id')
            ->where('sales.status', Sale::STATUS_COMPLETED)
            ->whereBetween('sales.sold_at', [$from, $to])
            ->selectRaw('sale_items.product_id, sale_items.product_name, SUM(sale_items.quantity) as quantity, SUM(sale_items.subtotal) as revenue')
            ->groupBy('sale_items.product_id', 'sale_items.product_name')
            ->orderByDesc('quantity')
            ->limit(10)
            ->get()
            ->map(fn ($row) => [
                'product_id' => (int) $row->product_id,
                'product_name' => $row->product_name,
                'quantity' => (int) $row->quantity,
                'revenue' => (float) $row->revenue,
            ])
            ->all();

        return response()->json([
            'data' => [
                'period' => ['from' => $from->toDateString(), 'to' => $to->toDateString()],
                'transactions' => $transactions,
                'gross_sales' => round($gross, 2),
                'discount' => round($discount, 2),
                'net_sales' => round($net, 2),
                'average_per_transaction' => $transactions > 0 ? round($net / $transactions, 2) : 0.0,
                'daily' => $daily,
                'by_payment_method' => $byMethod,
                'top_products' => $topProducts,
            ],
        ]);
    }

    public function purchases(Request $request): JsonResponse
    {
        [$from, $to] = $this->resolvePeriod($request);

        $base = fn () => Purchase::query()
            ->where('status', Purchase::STATUS_COMPLETED)
            ->whereRaw('COALESCE(purchased_at, created_at) BETWEEN ? AND ?', [$from, $to]);

        $bySupplier = DB::table('purchases')
            ->join('suppliers', 'suppliers.id', '=', 'purchases.supplier_id')
            ->selectRaw('suppliers.name as supplier, COUNT(*) as purchases, SUM(purchases.total) as total')
            ->where('purchases.status', Purchase::STATUS_COMPLETED)
            ->whereRaw('COALESCE(purchases.purchased_at, purchases.created_at) BETWEEN ? AND ?', [$from, $to])
            ->groupBy('suppliers.name')
            ->orderByDesc('total')
            ->get()
            ->map(fn ($row) => [
                'supplier' => $row->supplier,
                'purchases' => (int) $row->purchases,
                'total' => (float) $row->total,
            ])
            ->all();

        $headline = DB::table('stock_movements')
            ->selectRaw('type, COUNT(*) as movements, SUM(quantity) as quantity')
            ->whereBetween('created_at', [$from, $to])
            ->groupBy('type')
            ->get()
            ->keyBy('type');

        return response()->json([
            'data' => [
                'period' => ['from' => $from->toDateString(), 'to' => $to->toDateString()],
                'total_purchases' => round((float) $base()->sum('total'), 2),
                'transaction_count' => (int) $base()->count(),
                'by_supplier' => $bySupplier,
                'stock_movement_summary' => [
                    'in' => (int) ($headline['in']->quantity ?? 0),
                    'out' => (int) abs($headline['out']->quantity ?? 0),
                    'adjustment' => (int) ($headline['adjustment']->quantity ?? 0),
                ],
            ],
        ]);
    }

    /**
     * Riwayat stok pada periode tertentu: barang terjual, pembelian, dan
     * barang keluar (rusak/expired/diberikan) dirangkum per jenis pergerakan.
     *
     * @return array<string, mixed>
     */
    public function stockHistory(Request $request): JsonResponse
    {
        [$from, $to] = $this->resolvePeriod($request);

        $movements = fn () => StockMovement::query()->whereBetween('created_at', [$from, $to]);

        $netSales = (float) Sale::query()
            ->where('status', Sale::STATUS_COMPLETED)
            ->whereBetween('sold_at', [$from, $to])
            ->sum('total');

        $byMovementType = DB::table('stock_movements')
            ->selectRaw('type, COUNT(*) as movements, SUM(ABS(quantity)) as quantity')
            ->whereBetween('created_at', [$from, $to])
            ->groupBy('type')
            ->get()
            ->map(fn ($row) => [
                'type' => $row->type,
                'label' => match ($row->type) {
                    StockMovement::TYPE_IN => 'Barang masuk',
                    StockMovement::TYPE_OUT => 'Barang keluar',
                    default => 'Penyesuaian',
                },
                'total' => (float) $row->quantity,
                'movements' => (int) $row->movements,
            ])
            ->sortBy(fn (array $row) => array_search($row['type'], [StockMovement::TYPE_IN, StockMovement::TYPE_OUT, StockMovement::TYPE_ADJUSTMENT], true))
            ->values()
            ->all();

        $daily = DB::table('stock_movements')
            ->selectRaw('DATE(created_at) as date, COUNT(*) as transactions, SUM(quantity) as total')
            ->whereBetween('created_at', [$from, $to])
            ->groupByRaw('DATE(created_at)')
            ->orderBy('date')
            ->get()
            ->map(fn ($row) => [
                'date' => (string) $row->date,
                'transactions' => (int) $row->transactions,
                'total' => (float) $row->total,
            ])
            ->all();

        $topProducts = DB::table('sale_items')
            ->join('sales', 'sales.id', '=', 'sale_items.sale_id')
            ->where('sales.status', Sale::STATUS_COMPLETED)
            ->whereBetween('sales.sold_at', [$from, $to])
            ->selectRaw('sale_items.product_id, sale_items.product_name, SUM(sale_items.quantity) as quantity, SUM(sale_items.subtotal) as revenue')
            ->groupBy('sale_items.product_id', 'sale_items.product_name')
            ->orderByDesc('quantity')
            ->limit(10)
            ->get()
            ->map(fn ($row) => [
                'product_id' => (int) $row->product_id,
                'product_name' => $row->product_name,
                'quantity' => (int) $row->quantity,
                'revenue' => (float) $row->revenue,
            ])
            ->all();

        return response()->json([
            'data' => [
                'period' => ['from' => $from->toDateString(), 'to' => $to->toDateString()],
                'transactions' => (int) $movements()->count(),
                'total_sales' => round($netSales, 2),
                'by_movement_type' => $byMovementType,
                'daily' => $daily,
                'top_products' => $topProducts,
            ],
        ]);
    }

    public function stock(Request $request): JsonResponse
    {
        [$from, $to] = $this->resolvePeriod($request);

        $inventoryValue = (float) DB::table('products')->sum(DB::raw('stock * purchase_price'));

        $lowStock = Product::query()
            ->lowStock()
            ->orderBy('stock')
            ->limit(50)
            ->get(['id', 'name', 'sku', 'stock', 'min_stock'])
            ->map(fn (Product $product) => [
                'id' => $product->id,
                'name' => $product->name,
                'sku' => $product->sku,
                'stock' => $product->stock,
                'min_stock' => $product->min_stock,
            ])
            ->all();

        $history = DB::table('stock_movements')
            ->selectRaw('DATE(created_at) as date, type, SUM(quantity) as quantity, COUNT(*) as movements')
            ->whereBetween('created_at', [$from, $to])
            ->groupByRaw('DATE(created_at), type')
            ->orderBy('date')
            ->get()
            ->map(fn ($row) => [
                'date' => (string) $row->date,
                'type' => $row->type,
                'quantity' => (int) $row->quantity,
                'movements' => (int) $row->movements,
            ])
            ->all();

        return response()->json([
            'data' => [
                'period' => ['from' => $from->toDateString(), 'to' => $to->toDateString()],
                'products' => Product::count(),
                'total_stock' => (int) Product::sum('stock'),
                'inventory_value' => round($inventoryValue, 2),
                'low_stock_count' => Product::lowStock()->where('stock', '>', 0)->count(),
                'out_of_stock_count' => Product::where('stock', '<=', 0)->count(),
                'low_stock' => $lowStock,
                'history' => $history,
                'movement_count' => (int) StockMovement::whereBetween('created_at', [$from, $to])->count(),
            ],
        ]);
    }
}
