<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ExpenseRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->isOwner() ?? false;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'description' => ['required', 'string', 'max:150'],
            'amount' => ['required', 'numeric', 'gt:0'],
            'expense_date' => ['required', 'date'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'description.required' => 'Keterangan biaya wajib diisi.',
            'amount.required' => 'Jumlah biaya wajib diisi.',
            'amount.gt' => 'Jumlah biaya harus lebih dari 0.',
            'expense_date.required' => 'Tanggal biaya wajib diisi.',
        ];
    }
}
