<?php

namespace Database\Seeders;

use App\Models\Expense;
use App\Models\User;
use Illuminate\Database\Seeder;

class ExpenseSeeder extends Seeder
{
    public function run(): void
    {
        $owner = User::where('role', User::ROLE_OWNER)->firstOrFail();

        $expenses = [
            ['description' => 'Listrik toko', 'amount' => 450000, 'days_ago' => 20],
            ['description' => 'Gaji karyawan paruh waktu', 'amount' => 900000, 'days_ago' => 15],
            ['description' => 'Plastik kemasan dan nota', 'amount' => 125000, 'days_ago' => 10],
            ['description' => 'Internet dan kebersihan', 'amount' => 200000, 'days_ago' => 4],
        ];

        foreach ($expenses as $expense) {
            Expense::updateOrCreate(
                ['description' => $expense['description'], 'expense_date' => now()->subDays($expense['days_ago'])->toDateString()],
                [
                    'user_id' => $owner->id,
                    'amount' => $expense['amount'],
                    'expense_date' => now()->subDays($expense['days_ago'])->toDateString(),
                ],
            );
        }
    }
}
