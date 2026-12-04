<?php

namespace Database\Seeders;

use App\Models\Supplier;
use Illuminate\Database\Seeder;

class SupplierSeeder extends Seeder
{
    public function run(): void
    {
        $suppliers = [
            ['name' => 'PT Mainan Nusantara', 'phone' => '021-5566778', 'address' => 'Jl. Industri Raya No. 12, Jakarta'],
            ['name' => 'CV Ceria Toys', 'phone' => '022-3344556', 'address' => 'Jl. Soekarno Hatta No. 88, Bandung'],
            ['name' => 'UD Balok Pintar', 'phone' => '031-7788990', 'address' => 'Jl. Rungkut Industri No. 5, Surabaya'],
            ['name' => 'Distributor Boneka Lucu', 'phone' => '0274-556633', 'address' => 'Jl. Kaliurang Km 7, Yogyakarta'],
        ];

        foreach ($suppliers as $supplier) {
            Supplier::updateOrCreate(['name' => $supplier['name']], $supplier);
        }
    }
}
