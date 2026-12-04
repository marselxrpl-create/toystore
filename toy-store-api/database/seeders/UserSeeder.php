<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        $accounts = [
            ['name' => 'Owner Toy Store', 'email' => 'owner@toystore.test', 'role' => User::ROLE_OWNER],
            ['name' => 'Admin Toko', 'email' => 'admin@toystore.test', 'role' => User::ROLE_ADMIN],
            ['name' => 'Kasir Toko', 'email' => 'kasir@toystore.test', 'role' => User::ROLE_KASIR],
        ];

        foreach ($accounts as $account) {
            User::updateOrCreate(
                ['email' => $account['email']],
                [
                    'name' => $account['name'],
                    'role' => $account['role'],
                    'password' => Hash::make('password'),
                    'is_active' => true,
                    'email_verified_at' => now(),
                ],
            );
        }
    }
}
