<?php

namespace App\Services;

use App\Models\Product;
use App\Models\Purchase;
use App\Models\StockMovement;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class PurchaseService
{
    /**
     * Buat pembelian. Status awal draft sehingga stok BELUM bertambah.
     *
     * @param  array{supplier_id: int, items: array<int, array{product_id: int, quantity: int, unit_cost: float|int|string}>, notes?: string|null}  $data
     */
    public function create(array $data, User $user): Purchase
    {
        return DB::transaction(function () use ($data, $user) {
            $total = 0.0;
            $lines = [];

            foreach ($data['items'] as $item) {
                $product = Product::find($item['product_id']);

                if (! $product) {
                    throw ValidationException::withMessages([
                        'items' => "Produk dengan ID {$item['product_id']} tidak ditemukan.",
                    ]);
                }

                $quantity = (int) $item['quantity'];
                $unitCost = round((float) $item['unit_cost'], 2);

                if ($quantity < 1) {
                    throw ValidationException::withMessages([
                        'items' => 'Jumlah pembelian minimal 1.',
                    ]);
                }

                $lineTotal = round($quantity * $unitCost, 2);
                $total += $lineTotal;

                $lines[] = [
                    'product' => $product,
                    'quantity' => $quantity,
                    'unit_cost' => $unitCost,
                    'subtotal' => $lineTotal,
                ];
            }

            $purchase = Purchase::create([
                'invoice_number' => $this->nextInvoiceNumber(),
                'supplier_id' => $data['supplier_id'],
                'user_id' => $user->id,
                'total' => $total,
                'status' => Purchase::STATUS_DRAFT,
                'notes' => $data['notes'] ?? null,
            ]);

            foreach ($lines as $line) {
                $purchase->items()->create([
                    'product_id' => $line['product']->id,
                    'product_name' => $line['product']->name,
                    'quantity' => $line['quantity'],
                    'unit_cost' => $line['unit_cost'],
                    'subtotal' => $line['subtotal'],
                ]);
            }

            return $purchase->load(['items.product', 'supplier', 'user']);
        });
    }

    /**
     * Konfirmasi pembelian: stok bertambah dan harga beli produk diperbarui.
     */
    public function confirm(Purchase $purchase, User $user): Purchase
    {
        return DB::transaction(function () use ($purchase, $user) {
            /** @var Purchase $locked */
            $locked = Purchase::whereKey($purchase->id)->lockForUpdate()->firstOrFail();

            if ($locked->status !== Purchase::STATUS_DRAFT) {
                throw ValidationException::withMessages([
                    'status' => 'Hanya pembelian berstatus draft yang dapat dikonfirmasi.',
                ]);
            }

            $items = $locked->items()->get();

            if ($items->isEmpty()) {
                throw ValidationException::withMessages([
                    'items' => 'Pembelian tidak memiliki item.',
                ]);
            }

            $products = Product::whereIn('id', $items->pluck('product_id'))
                ->lockForUpdate()
                ->get()
                ->keyBy('id');

            foreach ($items as $item) {
                $product = $products->get($item->product_id);

                if (! $product) {
                    throw ValidationException::withMessages([
                        'items' => "Produk {$item->product_name} sudah tidak tersedia.",
                    ]);
                }

                $product->increment('stock', $item->quantity);
                $product->forceFill(['purchase_price' => $item->unit_cost])->save();

                StockMovement::create([
                    'product_id' => $product->id,
                    'user_id' => $user->id,
                    'type' => StockMovement::TYPE_IN,
                    'quantity' => $item->quantity,
                    'reason' => 'Pembelian '.$locked->invoice_number,
                    'reference_type' => 'purchase',
                    'reference_id' => $locked->id,
                ]);
            }

            $locked->forceFill([
                'status' => Purchase::STATUS_COMPLETED,
                'purchased_at' => now(),
            ])->save();

            return $locked->load(['items.product', 'supplier', 'user']);
        });
    }

    protected function nextInvoiceNumber(): string
    {
        $prefix = 'PO-'.now()->format('Ymd');

        $lastNumber = Purchase::where('invoice_number', 'like', $prefix.'-%')
            ->lockForUpdate()
            ->count();

        return $prefix.'-'.str_pad((string) ($lastNumber + 1), 4, '0', STR_PAD_LEFT);
    }
}
