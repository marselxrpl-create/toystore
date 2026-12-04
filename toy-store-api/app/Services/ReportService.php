<?php

namespace App\Services;

use App\Models\Expense;
use App\Models\Product;
use App\Models\Purchase;
use App\Models\Sale;
use Carbon\CarbonInterface;
use Illuminate\Support\Facades\DB;

class ReportService
{
    /**
     * Laporan laba/rugi.
     *
     * HPP diambil dari unit_cost yang tersimpan pada sale_items saat transaksi
     * terjadi, bukan dari total pembelian, karena pembelian bisa menjadi
     * persediaan yang belum terjual.
     *
     * @return array<string, mixed>
     */
    public function profitLoss(CarbonInterface $from, CarbonInterface $to): array
    {
        $start = $from->copy()->startOfDay();
        $end = $to->copy()->endOfDay();

        $salesBase = fn () => Sale::query()
            ->where('status', Sale::STATUS_COMPLETED)
            ->whereBetween('sold_at', [$start, $end]);

        $grossSales = (float) $salesBase()->sum('subtotal');
        $discount = (float) $salesBase()->sum('discount');
        $netSales = (float) $salesBase()->sum('total');
        $transactions = (int) $salesBase()->count();

        $hpp = (float) DB::table('sale_items')
            ->join('sales', 'sales.id', '=', 'sale_items.sale_id')
            ->where('sales.status', Sale::STATUS_COMPLETED)
            ->whereBetween('sales.sold_at', [$start, $end])
            ->sum(DB::raw('sale_items.quantity * sale_items.unit_cost'));

        $operationalCost = (float) Expense::query()
            ->whereDate('expense_date', '>=', $start->toDateString())
            ->whereDate('expense_date', '<=', $end->toDateString())
            ->sum('amount');

        // purchased_at bisa kosong pada data lama; created_at dipakai sebagai cadangan
        // agar total pembelian tidak terbaca Rp 0.
        $totalPurchases = (float) Purchase::query()
            ->where('status', Purchase::STATUS_COMPLETED)
            ->whereRaw('COALESCE(purchased_at, created_at) BETWEEN ? AND ?', [$start, $end])
            ->sum('total');

        // Rumus laba/rugi: hasil penjualan - total pembelian.
        $grossProfit = round($netSales - $totalPurchases, 2);
        $netProfit = round($grossProfit - $operationalCost, 2);

        $daily = DB::table('sales')
            ->selectRaw('DATE(sold_at) as date, COUNT(*) as transactions, SUM(subtotal) as subtotal, SUM(discount) as discount, SUM(total) as total')
            ->where('status', Sale::STATUS_COMPLETED)
            ->whereBetween('sold_at', [$start, $end])
            ->groupByRaw('DATE(sold_at)')
            ->orderBy('date')
            ->get()
            ->map(fn ($row) => [
                'date' => (string) $row->date,
                'transactions' => (int) $row->transactions,
                'subtotal' => (float) $row->subtotal,
                'discount' => (float) $row->discount,
                'total' => (float) $row->total,
            ])
            ->all();

        $bestSellers = DB::table('sale_items')
            ->join('sales', 'sales.id', '=', 'sale_items.sale_id')
            ->where('sales.status', Sale::STATUS_COMPLETED)
            ->whereBetween('sales.sold_at', [$start, $end])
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

        return [
            'period' => [
                'from' => $start->toDateString(),
                'to' => $end->toDateString(),
            ],
            'gross_sales' => round($grossSales, 2),
            'discount' => round($discount, 2),
            'returns' => 0.0,
            'net_sales' => round($netSales, 2),
            'transactions' => $transactions,
            'hpp' => round($hpp, 2),
            'gross_profit' => $grossProfit,
            'operational_cost' => round($operationalCost, 2),
            'net_profit' => $netProfit,
            'total_purchases' => round($totalPurchases, 2),
            'daily' => $daily,
            'best_sellers' => $bestSellers,
            'low_stock' => $this->lowStock(),
        ];
    }

    /**
     * @return array<int, array<string, mixed>>
     */
    public function lowStock(): array
    {
        return Product::query()
            ->lowStock()
            ->orderBy('stock')
            ->limit(10)
            ->get(['id', 'name', 'sku', 'stock', 'min_stock'])
            ->map(fn (Product $product) => [
                'id' => $product->id,
                'name' => $product->name,
                'sku' => $product->sku,
                'stock' => $product->stock,
                'min_stock' => $product->min_stock,
            ])
            ->all();
    }
}
