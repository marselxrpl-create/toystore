<?php

namespace Tests\Feature;

use App\Services\SaleService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Concerns\CreatesStoreData;
use Tests\TestCase;

class ProductManagementTest extends TestCase
{
    use CreatesStoreData, RefreshDatabase;

    public function test_admin_can_create_product_with_image(): void
    {
        Storage::fake('public');
        Sanctum::actingAs($this->userWithRole('admin'));

        $response = $this->postJson('/api/products', [
            'category_id' => $this->category()->id,
            'name' => 'Balok Susun 100 pcs',
            'sku' => 'TOY-777',
            'purchase_price' => 70000,
            'selling_price' => 115000,
            'stock' => 22,
            'min_stock' => 5,
            'image' => UploadedFile::fake()->image('balok.png'),
        ]);

        $response->assertCreated()->assertJsonPath('data.sku', 'TOY-777');
        $this->assertDatabaseHas('products', ['sku' => 'TOY-777', 'stock' => 22]);

        $imagePath = $response->json('data.image');
        $this->assertNotNull($imagePath);
        Storage::disk('public')->assertExists($imagePath);
    }

    public function test_sku_must_be_unique(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $this->product(['sku' => 'TOY-001']);

        $this->postJson('/api/products', [
            'category_id' => $this->category()->id,
            'name' => 'Produk Duplikat',
            'sku' => 'TOY-001',
            'purchase_price' => 1000,
            'selling_price' => 2000,
        ])->assertStatus(422)->assertJsonValidationErrors('sku');
    }

    public function test_product_with_transaction_history_cannot_be_deleted(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $kasir = $this->userWithRole('kasir');
        $product = $this->product(['stock' => 5]);

        app(SaleService::class)->create([
            'payment_method' => 'cash',
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
        ], $kasir);

        $this->deleteJson("/api/products/{$product->id}")->assertStatus(422);
        $this->assertDatabaseHas('products', ['id' => $product->id]);
    }

    public function test_product_without_history_can_be_deleted(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $product = $this->product();

        $this->deleteJson("/api/products/{$product->id}")->assertOk();
        $this->assertDatabaseMissing('products', ['id' => $product->id]);
    }

    public function test_product_search_and_low_stock_filter(): void
    {
        Sanctum::actingAs($this->userWithRole('kasir'));
        $this->product(['name' => 'Boneka Beruang', 'sku' => 'TOY-B1', 'stock' => 2, 'min_stock' => 5]);
        $this->product(['name' => 'Mobil RC', 'sku' => 'TOY-M1', 'stock' => 20, 'min_stock' => 5]);

        $search = $this->getJson('/api/products?search=Boneka')->assertOk();
        $this->assertCount(1, $search->json('data'));
        $this->assertSame('Boneka Beruang', $search->json('data.0.name'));

        $low = $this->getJson('/api/products?low_stock=1')->assertOk();
        $this->assertCount(1, $low->json('data'));
        $this->assertSame('TOY-B1', $low->json('data.0.sku'));
    }

    public function test_category_with_products_cannot_be_deleted(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));
        $category = $this->category();
        $this->product(['category_id' => $category->id]);

        $this->deleteJson("/api/categories/{$category->id}")->assertStatus(422);
    }

    public function test_admin_can_create_and_update_category(): void
    {
        Sanctum::actingAs($this->userWithRole('admin'));

        $id = $this->postJson('/api/categories', ['name' => 'Puzzle', 'description' => 'Puzzle kayu'])
            ->assertCreated()
            ->json('data.id');

        $this->putJson("/api/categories/{$id}", ['name' => 'Puzzle Edukatif'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Puzzle Edukatif');
    }
}
