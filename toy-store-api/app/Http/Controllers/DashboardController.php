<?php

namespace App\Http\Controllers;

use App\Models\Category;
use App\Models\Product;
use App\Models\Purchase;
use App\Models\Sale;
use App\Services\ReportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class DashboardController extends Controller
{
    public function __invoke(Request $request, ReportService $reportService): JsonResponse
    {
        $user = $request->user();
        $startOfDay = now()->startOfDay();
        $endOfDay = now()->endOfDay();
        $startOfMonth = now()->startOfMonth();
        $endOfMonth = now()->endOfMonth();

        $stats = [
            'products' => Product::count(),
            'categories' => Category::count(),
            'low_stock' => Product::lowStock()->where('stock', '>', 0)->count(),
            'out_of_stock' => Product::where('stock', '<=', 0)->count(),
            'safe_stock' => Product::whereColumn('stock', '>', 'min_stock')->count(),
        ];

        // Angka penjualan hanya untuk kasir (transaksinya sendiri) dan owner.
        // Admin mengelola stok & pembelian, bukan penjualan.
        if (! $user->isAdmin()) {
            $scopedSales = fn () => Sale::query()
                ->where('status', Sale::STATUS_COMPLETED)
                ->when($user->isKasir(), fn ($query) => $query->where('user_id', $user->id));

            $salesToday = (clone $scopedSales())->whereBetween('sold_at', [$startOfDay, $endOfDay]);
            $salesMonth = (clone $scopedSales())->whereBetween('sold_at', [$startOfMonth, $endOfMonth]);

            $stats['transactions_today'] = (int) (clone $salesToday)->count();
            $stats['revenue_today'] = round((float) (clone $salesToday)->sum('total'), 2);
            $stats['revenue_month'] = round((float) (clone $salesMonth)->sum('total'), 2);
        }

        $payload = [
            'role' => $user->role,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
                'role' => $user->role,
            ],
            'stats' => $stats,
            'low_stock_products' => $reportService->lowStock(),
        ];

        // Grafik, produk terlaris, dan data laba hanya untuk owner.
        if ($user->isOwner()) {
            $payload['chart'] = DB::table('sales')
                ->selectRaw('DATE(sold_at) as date, COUNT(*) as transactions, SUM(total) as total')
                ->where('status', Sale::STATUS_COMPLETED)
                ->whereBetween('sold_at', [now()->subDays(6)->startOfDay(), $endOfDay])
                ->groupByRaw('DATE(sold_at)')
                ->orderBy('date')
                ->get()
                ->map(fn ($row) => [
                    'date' => (string) $row->date,
                    'transactions' => (int) $row->transactions,
                    'total' => (float) $row->total,
                ])
                ->all();

            $payload['best_sellers'] = $this->bestSellers();
            $payload['profit'] = $reportService->profitLoss($startOfMonth, $endOfMonth);
        }

        if (! $user->isKasir()) {
            $payload['recent_purchases'] = Purchase::query()
                ->with('supplier')
                ->where('status', Purchase::STATUS_COMPLETED)
                ->latest('purchased_at')
                ->limit(5)
                ->get(['id', 'invoice_number', 'supplier_id', 'total', 'purchased_at'])
                ->map(fn (Purchase $purchase) => [
                    'id' => $purchase->id,
                    'invoice_number' => $purchase->invoice_number,
                    'supplier_name' => $purchase->supplier?->name,
                    'total' => (float) $purchase->total,
                    'purchased_at' => $purchase->purchased_at?->toIso8601String(),
                ])
                ->all();
        }

        return response()->json($payload);
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    protected function bestSellers(?int $userId = null): array
    {
        return DB::table('sale_items')
            ->join('sales', 'sales.id', '=', 'sale_items.sale_id')
            ->where('sales.status', Sale::STATUS_COMPLETED)
            ->when($userId, fn ($query) => $query->where('sales.user_id', $userId))
            ->whereBetween('sales.sold_at', [now()->subDays(30)->startOfDay(), now()->endOfDay()])
            ->selectRaw('sale_items.product_id, sale_items.product_name, SUM(sale_items.quantity) as quantity, SUM(sale_items.subtotal) as revenue')
            ->groupBy('sale_items.product_id', 'sale_items.product_name')
            ->orderByDesc('quantity')
            ->limit(5)
            ->get()
            ->map(fn ($row) => [
                'product_id' => (int) $row->product_id,
                'product_name' => $row->product_name,
                'quantity' => (int) $row->quantity,
                'revenue' => (float) $row->revenue,
            ])
            ->all();
    }
}
