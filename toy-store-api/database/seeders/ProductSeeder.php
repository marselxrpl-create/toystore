<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Database\Seeder;

class ProductSeeder extends Seeder
{
    public function run(): void
    {
        $products = [
            ['Mobil Remote Control Sport', 'Mobil-mobilan', 'TOY-001', 120000, 185000, 24, 5],
            ['Mobil Polisi Die-cast', 'Mobil-mobilan', 'TOY-002', 25000, 45000, 60, 10],
            ['Truk Kontainer Mini', 'Mobil-mobilan', 'TOY-003', 40000, 69000, 15, 5],
            ['Boneka Beruang Jumbo', 'Boneka', 'TOY-004', 95000, 150000, 18, 5],
            ['Boneka Kelinci Soft', 'Boneka', 'TOY-005', 45000, 79000, 32, 8],
            ['Boneka Unicorn Pelangi', 'Boneka', 'TOY-006', 65000, 110000, 4, 6],
            ['Balok Susun 100 pcs', 'Balok Susun', 'TOY-007', 70000, 115000, 22, 5],
            ['Balok Magnet Edukatif', 'Balok Susun', 'TOY-008', 85000, 135000, 12, 4],
            ['Puzzle Angka Kayu', 'Puzzle', 'TOY-009', 22000, 39000, 45, 10],
            ['Puzzle Hewan 48 pcs', 'Puzzle', 'TOY-010', 28000, 49000, 30, 8],
            ['Puzzle Peta Indonesia', 'Puzzle', 'TOY-011', 35000, 59000, 8, 5],
            ['Robot Edukasi STEM', 'Mainan Edukasi', 'TOY-012', 150000, 240000, 10, 3],
            ['Mikroskop Mainan Anak', 'Mainan Edukasi', 'TOY-013', 110000, 175000, 6, 4],
            ['Piano Anak Warna', 'Mainan Bayi', 'TOY-014', 55000, 95000, 20, 5],
            ['Rattle Bayi Set', 'Mainan Bayi', 'TOY-015', 30000, 55000, 2, 6],
            ['Action Figure Superhero', 'Action Figure', 'TOY-016', 75000, 125000, 14, 5],
            ['Action Figure Dino', 'Action Figure', 'TOY-017', 60000, 99000, 0, 5],
            ['Mobil RC Drift Elektrik', 'Mainan Elektronik', 'TOY-018', 180000, 285000, 9, 3],
            ['Gitar Mainan Elektrik', 'Mainan Elektronik', 'TOY-019', 95000, 155000, 11, 4],
            ['Kereta Api Baterai', 'Mainan Elektronik', 'TOY-020', 130000, 199000, 7, 3],
            ['Stroller Boneka', 'Boneka', 'TOY-021', 50000, 85000, 16, 5],
            ['Playdough Set 12 Warna', 'Mainan Edukasi', 'TOY-022', 32000, 58000, 25, 8],
        ];

        $categoryIds = Category::pluck('id', 'name');

        foreach ($products as [$name, $category, $sku, $purchasePrice, $sellingPrice, $stock, $minStock]) {
            Product::updateOrCreate(
                ['sku' => $sku],
                [
                    'category_id' => $categoryIds[$category],
                    'name' => $name,
                    'purchase_price' => $purchasePrice,
                    'selling_price' => $sellingPrice,
                    'stock' => $stock,
                    'min_stock' => $minStock,
                    'is_active' => true,
                ],
            );
        }
    }
}
