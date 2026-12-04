<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Concerns\CreatesStoreData;
use Tests\TestCase;

class StockMovementTest extends TestCase
{
    use CreatesStoreData, RefreshDatabase;

    public function test_stock_in_increases_stock(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 5]);

        $this->postJson('/api/stock-movements', [
            'product_id' => $product->id,
            'type' => 'in',
            'quantity' => 7,
            'reason' => 'Retur dari distributor',
        ])->assertCreated()->assertJsonPath('data.quantity', 7);

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 12]);
    }

    public function test_stock_out_decreases_stock_and_records_reason(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 5]);

        $this->postJson('/api/stock-movements', [
            'product_id' => $product->id,
            'type' => 'out',
            'quantity' => 2,
            'reason' => 'Barang rusak',
        ])->assertCreated();

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 3]);
        $this->assertDatabaseHas('stock_movements', [
            'product_id' => $product->id,
            'type' => 'out',
            'quantity' => -2,
            'reason' => 'Barang rusak',
        ]);
    }

    public function test_stock_out_beyond_available_is_rejected(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 2]);

        $this->postJson('/api/stock-movements', [
            'product_id' => $product->id,
            'type' => 'out',
            'quantity' => 5,
            'reason' => 'Barang hilang',
        ])->assertStatus(422);

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 2]);
    }

    public function test_adjustment_sets_absolute_stock(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 9]);

        $this->postJson('/api/stock-movements', [
            'product_id' => $product->id,
            'type' => 'adjustment',
            'quantity' => 4,
            'reason' => 'Hasil stock opname',
        ])->assertCreated();

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 4]);
        $this->assertDatabaseHas('stock_movements', ['product_id' => $product->id, 'type' => 'adjustment', 'quantity' => -5]);
    }

    public function test_reason_is_required_for_stock_out(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 5]);

        $this->postJson('/api/stock-movements', [
            'product_id' => $product->id,
            'type' => 'out',
            'quantity' => 1,
        ])->assertStatus(422)->assertJsonValidationErrors('reason');
    }

    public function test_kasir_cannot_record_stock_movement(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $product = $this->product(['stock' => 5]);

        $this->postJson('/api/stock-movements', [
            'product_id' => $product->id,
            'type' => 'in',
            'quantity' => 1,
        ])->assertStatus(403);
    }

    public function test_stock_out_movements_can_be_filtered_by_reason(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 10]);

        foreach (['Rusak', 'Expired', 'Diberikan ke pelanggan'] as $reason) {
            $this->postJson('/api/stock-movements', [
                'product_id' => $product->id,
                'type' => 'out',
                'quantity' => 1,
                'reason' => $reason,
            ])->assertCreated();
        }

        $this->getJson('/api/stock-movements?type=out')->assertOk()->assertJsonCount(3, 'data');
        $this->getJson('/api/stock-movements?type=out&reason=Rusak')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/stock-movements?type=out&reason=Expired')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/stock-movements?reason=Diberikan')->assertOk()->assertJsonCount(1, 'data');
    }
}
