<?php

namespace App\Http\Controllers\Concerns;

use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

trait ResolvesReportPeriod
{
    /**
     * Ubah filter periode menjadi rentang tanggal.
     *
     * @return array{0: Carbon, 1: Carbon}
     */
    protected function resolvePeriod(Request $request): array
    {
        $period = $request->string('period', 'month')->toString();
        $now = Carbon::now();

        return match ($period) {
            'today' => [$now->copy()->startOfDay(), $now->copy()->endOfDay()],
            'week' => [$now->copy()->startOfWeek(), $now->copy()->endOfWeek()],
            'month' => [$now->copy()->startOfMonth(), $now->copy()->endOfMonth()],
            'year' => [$now->copy()->startOfYear(), $now->copy()->endOfYear()],
            'custom' => $this->customRange($request),
            default => throw ValidationException::withMessages([
                'period' => 'Periode tidak dikenal. Gunakan today, week, month, year, atau custom.',
            ]),
        };
    }

    /**
     * @return array{0: Carbon, 1: Carbon}
     */
    protected function customRange(Request $request): array
    {
        $validated = $request->validate([
            'date_from' => ['required', 'date'],
            'date_to' => ['required', 'date', 'after_or_equal:date_from'],
        ]);

        return [
            Carbon::parse($validated['date_from'])->startOfDay(),
            Carbon::parse($validated['date_to'])->endOfDay(),
        ];
    }
}
