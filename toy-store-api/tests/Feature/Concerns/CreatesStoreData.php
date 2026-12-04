<?php

namespace Tests\Feature\Concerns;

use App\Models\Category;
use App\Models\Customer;
use App\Models\Product;
use App\Models\Supplier;
use App\Models\User;

trait CreatesStoreData
{
    protected function userWithRole(string $role, array $attributes = []): User
    {
        return User::create(array_merge([
            'name' => 'User '.ucfirst($role),
            'email' => $role.'.'.uniqid().'@toystore.test',
            'password' => 'password',
            'role' => $role,
            'is_active' => true,
        ], $attributes));
    }

    protected function category(string $name = 'Mobil-mobilan'): Category
    {
        return Category::firstOrCreate(['name' => $name]);
    }

    protected function product(array $attributes = []): Product
    {
        return Product::create(array_merge([
            'category_id' => $this->category()->id,
            'name' => 'Mobil Remote Control',
            'sku' => 'TOY-'.uniqid(),
            'purchase_price' => 30000,
            'selling_price' => 50000,
            'stock' => 10,
            'min_stock' => 3,
            'is_active' => true,
        ], $attributes));
    }

    protected function supplier(): Supplier
    {
        return Supplier::create(['name' => 'PT Mainan Nusantara', 'phone' => '021-123', 'address' => 'Jakarta']);
    }

    protected function customer(): Customer
    {
        return Customer::create(['name' => 'Ibu Rina', 'phone' => '0812']);
    }
}
