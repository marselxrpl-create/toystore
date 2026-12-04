<?php

namespace Database\Seeders;

use App\Models\Customer;
use App\Models\Product;
use App\Models\Sale;
use App\Models\StockMovement;
use App\Models\Supplier;
use App\Models\User;
use App\Services\PurchaseService;
use App\Services\SaleService;
use Illuminate\Database\Seeder;

class TransactionSeeder extends Seeder
{
    public function run(SaleService $saleService, PurchaseService $purchaseService): void
    {
        mt_srand(2026);

        $kasir = User::where('role', User::ROLE_KASIR)->firstOrFail();
        $admin = User::where('role', User::ROLE_ADMIN)->firstOrFail();
        $customerIds = Customer::pluck('id')->all();
        $products = Product::where('stock', '>=', 12)->get();

        if ($products->isEmpty()) {
            return;
        }

        // Riwayat penjualan 14 hari terakhir, dibuat lewat SaleService agar
        // stok, sale_items, dan stock_movements tetap konsisten.
        for ($day = 13; $day >= 0; $day--) {
            $salesCount = mt_rand(1, 3);

            for ($i = 0; $i < $salesCount; $i++) {
                $picked = $products->random(min(mt_rand(1, 2), $products->count()));
                $items = [];

                foreach (collect($picked)->flatten(1) as $product) {
                    $items[] = [
                        'product_id' => $product->id,
                        'quantity' => mt_rand(1, 2),
                    ];
                }

                $soldAt = now()->subDays($day)->setTime(mt_rand(9, 19), mt_rand(0, 59));

                try {
                    $sale = $saleService->create([
                        'customer_id' => $customerIds[array_rand($customerIds)],
                        'discount' => mt_rand(0, 100) < 20 ? 5000 : 0,
                        'payment_method' => ['cash', 'qris', 'transfer', 'debit'][mt_rand(0, 3)],
                        'items' => $items,
                    ], $kasir);
                } catch (\Illuminate\Validation\ValidationException) {
                    continue;
                }

                $sale->forceFill(['sold_at' => $soldAt, 'created_at' => $soldAt, 'updated_at' => $soldAt])->save();
                StockMovement::where('reference_type', 'sale')
                    ->where('reference_id', $sale->id)
                    ->update(['created_at' => $soldAt, 'updated_at' => $soldAt]);
            }
        }

        $supplier = Supplier::first();

        // Satu pembelian dikonfirmasi (stok bertambah) dan satu dibiarkan draft.
        $confirmed = $purchaseService->create([
            'supplier_id' => $supplier->id,
            'notes' => 'Restock boneka dan puzzle',
            'items' => [
                ['product_id' => Product::where('sku', 'TOY-004')->value('id'), 'quantity' => 12, 'unit_cost' => 95000],
                ['product_id' => Product::where('sku', 'TOY-009')->value('id'), 'quantity' => 24, 'unit_cost' => 22000],
            ],
        ], $admin);

        $purchaseService->confirm($confirmed, $admin);

        $purchaseService->create([
            'supplier_id' => $supplier->id,
            'notes' => 'Draft restock mainan elektronik',
            'items' => [
                ['product_id' => Product::where('sku', 'TOY-018')->value('id'), 'quantity' => 6, 'unit_cost' => 180000],
            ],
        ], $admin);
    }
}
