<?php

namespace App\Services;

use App\Models\Product;
use App\Models\StockMovement;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class StockService
{
    /**
     * Catat pergerakan stok manual (stok masuk, keluar, atau penyesuaian).
     * Setiap perubahan stok selalu meninggalkan jejak audit pada stock_movements.
     *
     * @param  array{product_id: int, type: string, quantity: int, reason?: string|null}  $data
     */
    public function record(array $data, User $user): StockMovement
    {
        return DB::transaction(function () use ($data, $user) {
            /** @var Product $product */
            $product = Product::whereKey($data['product_id'])->lockForUpdate()->firstOrFail();

            $type = $data['type'];
            $quantity = (int) $data['quantity'];
            $before = $product->stock;

            if ($type === StockMovement::TYPE_IN) {
                $product->increment('stock', $quantity);
                $delta = $quantity;
            } elseif ($type === StockMovement::TYPE_OUT) {
                if ($quantity > $product->stock) {
                    throw ValidationException::withMessages([
                        'quantity' => "Stok {$product->name} tidak cukup. Tersedia {$product->stock}.",
                    ]);
                }

                $product->decrement('stock', $quantity);
                $delta = -$quantity;
            } elseif ($type === StockMovement::TYPE_ADJUSTMENT) {
                $product->forceFill(['stock' => $quantity])->save();
                $delta = $quantity - $before;
            } else {
                throw ValidationException::withMessages([
                    'type' => 'Jenis pergerakan stok tidak dikenal.',
                ]);
            }

            return StockMovement::create([
                'product_id' => $product->id,
                'user_id' => $user->id,
                'type' => $type,
                'quantity' => $delta,
                'reason' => $data['reason'] ?? null,
                'reference_type' => 'manual',
                'reference_id' => null,
            ])->load(['product', 'user']);
        });
    }
}
