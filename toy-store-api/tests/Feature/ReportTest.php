<?php

namespace Tests\Feature;

use App\Models\Expense;
use App\Models\StockMovement;
use App\Services\PurchaseService;
use App\Services\SaleService;
use App\Services\StockService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Concerns\CreatesStoreData;
use Tests\TestCase;

class ReportTest extends TestCase
{
    use CreatesStoreData, RefreshDatabase;

    public function test_profit_loss_uses_purchase_total(): void
    {
        $owner = $this->userWithRole('owner');
        $kasir = $this->userWithRole('kasir');
        $admin = $this->userWithRole('admin');
        $product = $this->product(['stock' => 20, 'purchase_price' => 30000, 'selling_price' => 50000]);

        // Penjualan: 2 x 50.000 = 100.000, HPP 2 x 30.000 = 60.000.
        app(SaleService::class)->create([
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
        ], $kasir);

        $purchase = app(PurchaseService::class)->create([
            'supplier_id' => $this->supplier()->id,
            'items' => [['product_id' => $product->id, 'quantity' => 50, 'unit_cost' => 30000]],
        ], $admin);
        app(PurchaseService::class)->confirm($purchase, $admin);

        Expense::create([
            'user_id' => $owner->id,
            'description' => 'Listrik toko',
            'amount' => 15000,
            'expense_date' => now()->toDateString(),
        ]);

        Sanctum::actingAs($owner);
        $response = $this->getJson('/api/reports/profit-loss?period=today')->assertOk();

        $this->assertEquals(100000, $response->json('data.net_sales'));
        $this->assertEquals(60000, $response->json('data.hpp'));
        $this->assertEquals(100000 - 1500000, $response->json('data.gross_profit'));
        $this->assertEquals(15000, $response->json('data.operational_cost'));
        $this->assertEquals(100000 - 1500000 - 15000, $response->json('data.net_profit'));
        $this->assertEquals(1500000, $response->json('data.total_purchases'));
        $this->assertSame(1, $response->json('data.transactions'));
    }

    public function test_discount_reduces_net_sales_and_profit(): void
    {
        $owner = $this->userWithRole('owner');
        $kasir = $this->userWithRole('kasir');
        $product = $this->product(['stock' => 10, 'purchase_price' => 30000, 'selling_price' => 50000]);

        app(SaleService::class)->create([
            'payment_method' => 'cash',
            'discount' => 20000,
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
        ], $kasir);

        Sanctum::actingAs($owner);
        $response = $this->getJson('/api/reports/profit-loss?period=today')->assertOk();

        $this->assertEquals(100000, $response->json('data.gross_sales'));
        $this->assertEquals(20000, $response->json('data.discount'));
        $this->assertEquals(80000, $response->json('data.net_sales'));
        $this->assertEquals(80000, $response->json('data.gross_profit'));
    }

    public function test_report_only_counts_sales_inside_the_selected_period(): void
    {
        $owner = $this->userWithRole('owner');
        $kasir = $this->userWithRole('kasir');
        $product = $this->product(['stock' => 10, 'purchase_price' => 30000, 'selling_price' => 50000]);

        $oldSale = app(SaleService::class)->create([
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ], $kasir);

        $oldSale->forceFill(['sold_at' => now()->subMonths(3)])->save();

        Sanctum::actingAs($owner);

        $this->getJson('/api/reports/profit-loss?period=today')
            ->assertOk()
            ->assertJsonPath('data.net_sales', 0);

        $from = now()->subMonths(3)->startOfMonth()->toDateString();
        $to = now()->subMonths(3)->endOfMonth()->toDateString();

        $this->getJson("/api/reports/profit-loss?period=custom&date_from={$from}&date_to={$to}")
            ->assertOk()
            ->assertJsonPath('data.net_sales', 50000);
    }

    public function test_sales_report_and_stock_report_are_available_for_admin(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $this->product(['stock' => 1, 'min_stock' => 5]);

        $this->getJson('/api/reports/sales?period=month')->assertOk();
        $this->getJson('/api/reports/purchases?period=month')->assertOk();

        $this->getJson('/api/reports/stock?period=month')
            ->assertOk()
            ->assertJsonPath('data.low_stock_count', 1)
            ->assertJsonPath('data.total_stock', 1);
    }

    public function test_stock_history_report_summarizes_sales_purchases_and_stock_out(): void
    {
        $owner = $this->userWithRole('owner');
        $kasir = $this->userWithRole('kasir');
        $admin = $this->userWithRole('admin');
        $product = $this->product(['stock' => 20, 'purchase_price' => 30000, 'selling_price' => 50000]);

        // Barang terjual: 2 x 50.000 = 100.000 (stok keluar).
        app(SaleService::class)->create([
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
        ], $kasir);

        // Pembelian masuk (stok masuk).
        $purchase = app(PurchaseService::class)->create([
            'supplier_id' => $this->supplier()->id,
            'items' => [['product_id' => $product->id, 'quantity' => 10, 'unit_cost' => 30000]],
        ], $admin);
        app(PurchaseService::class)->confirm($purchase, $admin);

        // Barang keluar di luar penjualan.
        app(StockService::class)->record([
            'product_id' => $product->id,
            'type' => StockMovement::TYPE_OUT,
            'quantity' => 1,
            'reason' => 'Rusak',
        ], $admin);

        Sanctum::actingAs($owner);
        $response = $this->getJson('/api/reports/stock-history?period=today')->assertOk();

        $this->assertEquals(100000, $response->json('data.total_sales'));
        $this->assertSame(3, $response->json('data.transactions'));
        $this->assertEquals(2, $response->json('data.top_products.0.quantity'));
        $this->assertEquals('Mobil Remote Control', $response->json('data.top_products.0.product_name'));

        $byType = collect($response->json('data.by_movement_type'))->pluck('total', 'type');
        $this->assertEquals(10, $byType['in']);
        $this->assertEquals(3, $byType['out']);
        $this->assertNotEmpty($response->json('data.daily'));

        $this->getJson('/api/reports/stock-history?period=kemarin')->assertStatus(422);
    }

    public function test_stock_history_report_supports_a_custom_month_range(): void
    {
        $owner = $this->userWithRole('owner');
        $kasir = $this->userWithRole('kasir');
        $product = $this->product(['stock' => 10, 'purchase_price' => 30000, 'selling_price' => 50000]);

        $sale = app(SaleService::class)->create([
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ], $kasir);
        $sale->forceFill(['sold_at' => now()->subMonths(2)])->save();

        Sanctum::actingAs($owner);
        $oldMonth = now()->subMonths(2);

        $this->getJson('/api/reports/stock-history?period=today')
            ->assertOk()
            ->assertJsonPath('data.total_sales', 0);

        $this->getJson(sprintf(
            '/api/reports/stock-history?period=custom&date_from=%s&date_to=%s',
            $oldMonth->copy()->startOfMonth()->toDateString(),
            $oldMonth->copy()->endOfMonth()->toDateString(),
        ))->assertOk()->assertJsonPath('data.total_sales', 50000);
    }

    public function test_unknown_period_is_rejected(): void
    {
        Sanctum::actingAs($this->userWithRole('owner'));

        $this->getJson('/api/reports/profit-loss?period=kemarin')->assertStatus(422);
    }
}
