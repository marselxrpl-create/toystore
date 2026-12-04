<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Concerns\CreatesStoreData;
use Tests\TestCase;

class RoleAccessTest extends TestCase
{
    use CreatesStoreData, RefreshDatabase;

    public function test_kasir_cannot_manage_master_data(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $category = $this->category();

        $this->postJson('/api/products', [
            'category_id' => $category->id,
            'name' => 'Produk Baru',
            'sku' => 'TOY-NEW',
            'purchase_price' => 10000,
            'selling_price' => 15000,
        ])->assertStatus(403);

        $this->postJson('/api/categories', ['name' => 'Kategori Baru'])->assertStatus(403);
        $this->postJson('/api/suppliers', ['name' => 'Supplier Baru'])->assertStatus(403);
        $this->assertDatabaseCount('products', 0);
    }

    public function test_kasir_cannot_access_profit_loss_report(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));

        $this->getJson('/api/reports/profit-loss')->assertStatus(403);
        $this->getJson('/api/reports/stock-history')->assertStatus(403);
    }

    public function test_admin_cannot_access_profit_loss_or_user_management(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));

        $this->getJson('/api/reports/profit-loss')->assertStatus(403);
        $this->getJson('/api/users')->assertStatus(403);
        $this->getJson('/api/reports/sales')->assertOk();
    }

    public function test_owner_can_access_every_report_and_user_management(): void
    {
        Sanctum::actingAs($this->userWithRole('owner'));

        $this->getJson('/api/reports/profit-loss')->assertOk();
        $this->getJson('/api/reports/sales')->assertOk();
        $this->getJson('/api/users')->assertOk();
    }

    public function test_kasir_only_sees_their_own_sales_history(): void
    {
        $kasirA = $this->userWithRole('kasir', ['email' => 'kasir.a@toystore.test']);
        $kasirB = $this->userWithRole('kasir', ['email' => 'kasir.b@toystore.test']);
        $product = $this->product(['stock' => 20]);

        Sanctum::actingAs($kasirA);
        $this->postJson('/api/sales', [
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ])->assertCreated();

        Sanctum::actingAs($kasirB);
        $this->getJson('/api/sales')->assertOk()->assertJsonCount(0, 'data');

        Sanctum::actingAs($kasirA);
        $this->getJson('/api/sales')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_dashboard_hides_profit_data_from_kasir(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $this->getJson('/api/dashboard')
            ->assertOk()
            ->assertJsonMissingPath('profit')
            ->assertJsonMissingPath('chart')
            ->assertJsonMissingPath('best_sellers')
            ->assertJsonStructure(['stats' => ['revenue_month', 'transactions_today']]);

        Sanctum::actingAs($this->userWithRole('owner'));
        $this->getJson('/api/dashboard')->assertOk()->assertJsonStructure(['profit' => ['net_profit', 'gross_profit', 'hpp']]);
    }

    public function test_dashboard_hides_sales_analytics_and_profit_from_admin(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));

        $this->getJson('/api/dashboard')
            ->assertOk()
            ->assertJsonMissingPath('profit')
            ->assertJsonMissingPath('chart')
            ->assertJsonMissingPath('best_sellers')
            ->assertJsonMissingPath('stats.revenue_today')
            ->assertJsonMissingPath('stats.revenue_month')
            ->assertJsonMissingPath('stats.transactions_today')
            ->assertJsonStructure([
                'stats' => ['products', 'categories', 'low_stock', 'out_of_stock', 'safe_stock'],
                'recent_purchases',
            ]);
    }

    public function test_owner_dashboard_includes_sales_analytics_and_profit(): void
    {
        Sanctum::actingAs($this->userWithRole('owner'));

        $this->getJson('/api/dashboard')
            ->assertOk()
            ->assertJsonStructure([
                'chart',
                'best_sellers',
                'profit' => ['net_profit', 'gross_profit', 'hpp'],
                'stats' => ['revenue_today', 'revenue_month', 'transactions_today'],
            ]);
    }
}
