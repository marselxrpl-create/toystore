<?php

namespace App\Services;

use App\Models\Product;
use App\Models\Sale;
use App\Models\StockMovement;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class SaleService
{
    /**
     * Simpan transaksi penjualan.
     *
     * Semua perhitungan harga, validasi stok, pengurangan stok dan pencatatan
     * pergerakan stok dilakukan di dalam satu database transaction. Jika salah
     * satu langkah gagal, seluruh perubahan dibatalkan (tidak ada stok parsial).
     *
     * @param  array{items: array<int, array{product_id: int, quantity: int}>, customer_id?: int|null, discount?: float|int|string, payment_method?: string, paid_amount?: float|int|string, notes?: string|null}  $data
     */
    public function create(array $data, User $user): Sale
    {
        return DB::transaction(function () use ($data, $user) {
            /** @var array<int, int> $quantities */
            $quantities = [];

            foreach ($data['items'] as $item) {
                $productId = (int) $item['product_id'];
                $quantities[$productId] = ($quantities[$productId] ?? 0) + (int) $item['quantity'];
            }

            // lockForUpdate mencegah dua kasir menjual stok yang sama secara bersamaan.
            $products = Product::whereIn('id', array_keys($quantities))
                ->lockForUpdate()
                ->get()
                ->keyBy('id');

            $subtotal = 0.0;
            $lines = [];

            foreach ($quantities as $productId => $quantity) {
                $product = $products->get($productId);

                if (! $product || ! $product->is_active) {
                    throw ValidationException::withMessages([
                        'items' => "Produk dengan ID {$productId} tidak tersedia.",
                    ]);
                }

                if ($quantity < 1) {
                    throw ValidationException::withMessages([
                        'items' => 'Jumlah produk minimal 1.',
                    ]);
                }

                if ($product->stock < $quantity) {
                    throw ValidationException::withMessages([
                        'items' => "Stok {$product->name} tidak cukup. Tersedia {$product->stock}, diminta {$quantity}.",
                    ]);
                }

                $lineSubtotal = round((float) $product->selling_price * $quantity, 2);
                $subtotal += $lineSubtotal;

                $lines[] = [
                    'product' => $product,
                    'quantity' => $quantity,
                    'unit_price' => (float) $product->selling_price,
                    'unit_cost' => (float) $product->purchase_price,
                    'subtotal' => $lineSubtotal,
                ];
            }

            $discount = round((float) ($data['discount'] ?? 0), 2);

            if ($discount < 0) {
                $discount = 0;
            }

            if ($discount > $subtotal) {
                throw ValidationException::withMessages([
                    'discount' => 'Diskon tidak boleh melebihi subtotal.',
                ]);
            }

            $total = round($subtotal - $discount, 2);
            $paidAmount = isset($data['paid_amount']) ? round((float) $data['paid_amount'], 2) : $total;

            if ($paidAmount < $total) {
                throw ValidationException::withMessages([
                    'paid_amount' => 'Jumlah pembayaran kurang dari total transaksi.',
                ]);
            }

            $sale = Sale::create([
                'invoice_number' => $this->nextInvoiceNumber(),
                'customer_id' => $data['customer_id'] ?? null,
                'user_id' => $user->id,
                'subtotal' => $subtotal,
                'discount' => $discount,
                'total' => $total,
                'paid_amount' => $paidAmount,
                'payment_method' => $data['payment_method'] ?? 'cash',
                'status' => Sale::STATUS_COMPLETED,
                'notes' => $data['notes'] ?? null,
                'sold_at' => now(),
            ]);

            foreach ($lines as $line) {
                $sale->items()->create([
                    'product_id' => $line['product']->id,
                    'product_name' => $line['product']->name,
                    'quantity' => $line['quantity'],
                    'unit_price' => $line['unit_price'],
                    'unit_cost' => $line['unit_cost'],
                    'subtotal' => $line['subtotal'],
                ]);

                $line['product']->decrement('stock', $line['quantity']);

                StockMovement::create([
                    'product_id' => $line['product']->id,
                    'user_id' => $user->id,
                    'type' => StockMovement::TYPE_OUT,
                    'quantity' => $line['quantity'],
                    'reason' => 'Penjualan '.$sale->invoice_number,
                    'reference_type' => 'sale',
                    'reference_id' => $sale->id,
                ]);
            }

            return $sale->load(['items.product', 'customer', 'user']);
        });
    }

    protected function nextInvoiceNumber(): string
    {
        $prefix = 'INV-'.now()->format('Ymd');

        $lastNumber = Sale::where('invoice_number', 'like', $prefix.'-%')
            ->lockForUpdate()
            ->count();

        return $prefix.'-'.str_pad((string) ($lastNumber + 1), 4, '0', STR_PAD_LEFT);
    }
}
