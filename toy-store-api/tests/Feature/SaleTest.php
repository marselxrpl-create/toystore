<?php

namespace Tests\Feature;

use App\Models\Sale;
use App\Models\StockMovement;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Concerns\CreatesStoreData;
use Tests\TestCase;

class SaleTest extends TestCase
{
    use CreatesStoreData, RefreshDatabase;

    public function test_sale_is_saved_and_stock_is_reduced(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $product = $this->product(['stock' => 10, 'selling_price' => 50000, 'purchase_price' => 30000]);

        $response = $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'discount' => 5000,
            'paid_amount' => 100000,
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
        ]);

        $response->assertCreated();
        $this->assertEquals(100000, $response->json('data.subtotal'));
        $this->assertEquals(5000, $response->json('data.discount'));
        $this->assertEquals(95000, $response->json('data.total'));
        $this->assertEquals(5000, $response->json('data.change'));

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 8]);
        $this->assertDatabaseHas('sale_items', [
            'product_id' => $product->id,
            'quantity' => 2,
            'unit_price' => 50000,
            'unit_cost' => 30000,
        ]);
        $this->assertDatabaseHas('stock_movements', [
            'product_id' => $product->id,
            'type' => StockMovement::TYPE_OUT,
            'quantity' => 2,
            'reference_type' => 'sale',
        ]);
    }

    public function test_sale_rejected_when_stock_is_insufficient_even_if_client_sends_price(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $product = $this->product(['stock' => 3]);

        $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'items' => [
                ['product_id' => $product->id, 'quantity' => 5, 'unit_price' => 1000, 'subtotal' => 5000],
            ],
        ])->assertStatus(422);

        $this->assertDatabaseHas('products', ['id' => $product->id, 'stock' => 3]);
        $this->assertDatabaseCount('sales', 0);
        $this->assertDatabaseCount('sale_items', 0);
    }

    public function test_failed_sale_does_not_create_partial_stock_movement(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $available = $this->product(['stock' => 10, 'name' => 'Tersedia']);
        $scarce = $this->product(['stock' => 1, 'name' => 'Langka']);

        $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'items' => [
                ['product_id' => $available->id, 'quantity' => 2],
                ['product_id' => $scarce->id, 'quantity' => 5],
            ],
        ])->assertStatus(422);

        // Produk pertama tidak boleh ikut terpotong karena transaksi dibatalkan seluruhnya.
        $this->assertDatabaseHas('products', ['id' => $available->id, 'stock' => 10]);
        $this->assertDatabaseHas('products', ['id' => $scarce->id, 'stock' => 1]);
        $this->assertDatabaseCount('stock_movements', 0);
        $this->assertDatabaseCount('sales', 0);
    }

    public function test_server_calculates_total_from_database_price(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $product = $this->product(['stock' => 5, 'selling_price' => 75000]);

        $response = $this->postJson('/api/sales', [
            'payment_method' => 'qris',
            'items' => [['product_id' => $product->id, 'quantity' => 1, 'unit_price' => 1]],
        ]);

        $response->assertCreated();
        $this->assertEquals(75000, $response->json('data.total'));
        $this->assertEquals(75000, $response->json('data.items.0.unit_price'));
    }

    public function test_each_sale_gets_a_unique_invoice_number(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $product = $this->product(['stock' => 10]);

        $first = $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ])->json('data.invoice_number');

        $second = $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ])->json('data.invoice_number');

        $this->assertNotSame($first, $second);
        $this->assertSame(2, Sale::count());
        $this->assertMatchesRegularExpression('/^INV-\d{8}-\d{4}$/', $first);
    }

    public function test_payment_less_than_total_is_rejected(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $product = $this->product(['stock' => 5, 'selling_price' => 50000]);

        $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'paid_amount' => 20000,
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ])->assertStatus(422);

        $this->assertDatabaseCount('sales', 0);
    }

    public function test_cashier_cannot_read_another_cashiers_receipt(): void
    {
        $owner = $this->userWithRole('kasir', ['email' => 'pemilik.nota@toystore.test']);
        $other = $this->userWithRole('kasir', ['email' => 'lain.nota@toystore.test']);
        $product = $this->product(['stock' => 5]);

        Sanctum::actingAs($owner);
        $saleId = $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ])->json('data.id');

        Sanctum::actingAs($other);
        $this->getJson("/api/sales/{$saleId}")->assertStatus(403);
    }
}
