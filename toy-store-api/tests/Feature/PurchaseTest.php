<?php

namespace Tests\Feature;

use App\Models\Purchase;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Concerns\CreatesStoreData;
use Tests\TestCase;

class PurchaseTest extends TestCase
{
    use CreatesStoreData, RefreshDatabase;

    public function test_purchase_is_created_as_draft_without_increasing_stock(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 4]);
        $supplier = $this->supplier();

        $response = $this->postJson('/api/purchases', [
            'supplier_id' => $supplier->id,
            'notes' => 'Restock awal',
            'items' => [['product_id' => $product->id, 'quantity' => 6, 'unit_cost' => 32000]],
        ]);

        $response->assertCreated()->assertJsonPath('data.status', Purchase::STATUS_DRAFT);
        $this->assertEquals(192000, $response->json('data.total'));
        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 4]);
        $this->assertDatabaseCount('stock_movements', 0);
    }

    public function test_confirming_purchase_increases_stock_and_updates_purchase_price(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 4, 'purchase_price' => 30000]);
        $supplier = $this->supplier();

        $purchaseId = $this->postJson('/api/purchases', [
            'supplier_id' => $supplier->id,
            'items' => [['product_id' => $product->id, 'quantity' => 6, 'unit_cost' => 32000]],
        ])->json('data.id');

        $this->postJson("/api/purchases/{$purchaseId}/confirm")
            ->assertOk()
            ->assertJsonPath('data.status', Purchase::STATUS_COMPLETED);

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 10, 'purchase_price' => 32000]);
        $this->assertDatabaseHas('stock_movements', [
            'product_id' => $product->id,
            'type' => 'in',
            'quantity' => 6,
            'reference_type' => 'purchase',
            'reference_id' => $purchaseId,
        ]);
    }

    public function test_purchase_cannot_be_confirmed_twice(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product(['stock' => 1]);
        $supplier = $this->supplier();

        $purchaseId = $this->postJson('/api/purchases', [
            'supplier_id' => $supplier->id,
            'items' => [['product_id' => $product->id, 'quantity' => 3, 'unit_cost' => 10000]],
        ])->json('data.id');

        $this->postJson("/api/purchases/{$purchaseId}/confirm")->assertOk();
        $this->postJson("/api/purchases/{$purchaseId}/confirm")->assertStatus(422);

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 4]);
        $this->assertSame(1, \App\Models\StockMovement::count());
    }

    public function test_kasir_cannot_create_purchase(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $product = $this->product();
        $supplier = $this->supplier();

        $this->postJson('/api/purchases', [
            'supplier_id' => $supplier->id,
            'items' => [['product_id' => $product->id, 'quantity' => 1, 'unit_cost' => 10000]],
        ])->assertStatus(403);
    }

    public function test_purchase_requires_at_least_one_item(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));

        $this->postJson('/api/purchases', [
            'supplier_id' => $this->supplier()->id,
            'items' => [],
        ])->assertStatus(422);
    }
}
