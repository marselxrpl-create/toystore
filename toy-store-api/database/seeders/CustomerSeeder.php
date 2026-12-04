<?php

namespace Database\Seeders;

use App\Models\Customer;
use Illuminate\Database\Seeder;

class CustomerSeeder extends Seeder
{
    public function run(): void
    {
        $customers = [
            ['name' => 'Ibu Rina', 'phone' => '081234567001', 'address' => 'Jl. Melati No. 3'],
            ['name' => 'Bapak Andi', 'phone' => '081234567002', 'address' => 'Jl. Kenanga No. 10'],
            ['name' => 'Ibu Sari', 'phone' => '081234567003', 'address' => 'Jl. Anggrek No. 21'],
            ['name' => 'Bapak Dodi', 'phone' => '081234567004', 'address' => 'Jl. Mawar No. 8'],
            ['name' => 'Umum', 'phone' => null, 'address' => null],
        ];

        foreach ($customers as $customer) {
            Customer::updateOrCreate(['name' => $customer['name']], $customer);
        }
    }
}
