<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin \App\Models\Sale */
class SaleResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'invoice_number' => $this->invoice_number,
            'customer_id' => $this->customer_id,
            'customer' => $this->whenLoaded('customer', fn () => [
                'id' => $this->customer?->id,
                'name' => $this->customer?->name,
                'phone' => $this->customer?->phone,
            ]),
            'user' => new UserResource($this->whenLoaded('user')),
            'subtotal' => (float) $this->subtotal,
            'discount' => (float) $this->discount,
            'total' => (float) $this->total,
            'paid_amount' => (float) $this->paid_amount,
            'change' => round((float) $this->paid_amount - (float) $this->total, 2),
            'payment_method' => $this->payment_method,
            'status' => $this->status,
            'notes' => $this->notes,
            'sold_at' => $this->sold_at?->toIso8601String(),
            'items' => SaleItemResource::collection($this->whenLoaded('items')),
        ];
    }
}
