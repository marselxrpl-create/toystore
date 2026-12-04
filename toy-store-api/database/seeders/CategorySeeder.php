<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            ['name' => 'Mobil-mobilan', 'description' => 'Mobil, truk, dan kendaraan mainan'],
            ['name' => 'Boneka', 'description' => 'Boneka hewan dan karakter lucu'],
            ['name' => 'Balok Susun', 'description' => 'Balok konstruksi dan building block'],
            ['name' => 'Puzzle', 'description' => 'Puzzle kayu dan karton'],
            ['name' => 'Mainan Edukasi', 'description' => 'Mainan belajar sains dan motorik'],
            ['name' => 'Mainan Bayi', 'description' => 'Mainan aman untuk bayi dan balita'],
            ['name' => 'Action Figure', 'description' => 'Figur karakter dan koleksi'],
            ['name' => 'Mainan Elektronik', 'description' => 'Mainan bertenaga baterai dan listrik'],
        ];

        foreach ($categories as $category) {
            Category::updateOrCreate(['name' => $category['name']], $category);
        }
    }
}
