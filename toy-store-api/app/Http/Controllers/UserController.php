<?php

namespace App\Http\Controllers;

use App\Http\Requests\UserRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class UserController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $users = User::query()
            ->when($request->filled('search'), fn ($query) => $query->where(function ($q) use ($request) {
                $q->where('name', 'like', '%'.$request->string('search').'%')
                    ->orWhere('email', 'like', '%'.$request->string('search').'%');
            }))
            ->when($request->filled('role'), fn ($query) => $query->where('role', $request->string('role')))
            ->orderBy('name')
            ->get();

        return response()->json(['data' => UserResource::collection($users)]);
    }

    public function store(UserRequest $request): JsonResponse
    {
        $user = User::create($request->validated());

        return response()->json([
            'message' => 'Akun pengguna berhasil dibuat.',
            'data' => new UserResource($user),
        ], 201);
    }

    public function update(UserRequest $request, User $user): JsonResponse
    {
        $data = $request->validated();

        if (empty($data['password'])) {
            unset($data['password']);
        }

        $user->update($data);

        return response()->json([
            'message' => 'Akun pengguna berhasil diperbarui.',
            'data' => new UserResource($user),
        ]);
    }

    public function destroy(Request $request, User $user): JsonResponse
    {
        if ($request->user()->id === $user->id) {
            throw ValidationException::withMessages([
                'user' => 'Anda tidak dapat menghapus akun sendiri.',
            ]);
        }

        if ($user->isOwner() && User::where('role', User::ROLE_OWNER)->count() <= 1) {
            throw ValidationException::withMessages([
                'user' => 'Minimal harus ada satu akun owner.',
            ]);
        }

        if ($user->sales()->exists() || $user->purchases()->exists()) {
            $user->forceFill(['is_active' => false])->save();

            return response()->json([
                'message' => 'Pengguna memiliki riwayat transaksi, akun dinonaktifkan agar audit tetap utuh.',
            ]);
        }

        $user->tokens()->delete();
        $user->delete();

        return response()->json(['message' => 'Akun pengguna berhasil dihapus.']);
    }
}
