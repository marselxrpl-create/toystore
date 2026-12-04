<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Feature\Concerns\CreatesStoreData;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use CreatesStoreData, RefreshDatabase;

    public function test_user_can_login_with_valid_credentials(): void
    {
        $user = $this->userWithRole('kasir', ['email' => 'kasir@toystore.test']);

        $response = $this->postJson('/api/login', [
            'email' => 'kasir@toystore.test',
            'password' => 'password',
            'device_name' => 'phpunit',
        ]);

        $response->assertOk()
            ->assertJsonPath('user.role', 'kasir')
            ->assertJsonStructure(['token', 'user' => ['id', 'name', 'email', 'role']]);

        $this->assertNotEmpty($response->json('token'));
        $this->assertDatabaseHas('personal_access_tokens', ['tokenable_id' => $user->id]);
    }

    public function test_login_fails_with_wrong_password(): void
    {
        $this->userWithRole('kasir', ['email' => 'kasir@toystore.test']);

        $this->postJson('/api/login', [
            'email' => 'kasir@toystore.test',
            'password' => 'password-salah',
        ])->assertStatus(422)->assertJsonPath('message', 'Email atau password salah.');
    }

    public function test_inactive_user_cannot_login(): void
    {
        $this->userWithRole('kasir', ['email' => 'nonaktif@toystore.test', 'is_active' => false]);

        $this->postJson('/api/login', [
            'email' => 'nonaktif@toystore.test',
            'password' => 'password',
        ])->assertStatus(422);
    }

    public function test_password_is_hashed_in_database(): void
    {
        $user = $this->userWithRole('admin', ['email' => 'admin@toystore.test']);

        $this->assertNotSame('password', User::find($user->id)->password);
    }

    public function test_logout_revokes_the_current_token(): void
    {
        $user = $this->userWithRole('owner');
        $token = $user->createToken('phpunit')->plainTextToken;

        $this->withHeader('Authorization', 'Bearer '.$token)
            ->postJson('/api/logout')
            ->assertOk();

        // Guard Sanctum menyimpan user pada instance aplikasi yang sama selama
        // pengujian, jadi state-nya di-reset agar permintaan berikutnya benar-benar
        // memakai token yang sudah dihapus.
        $this->app['auth']->forgetGuards();

        $this->withHeader('Authorization', 'Bearer '.$token)
            ->getJson('/api/dashboard')
            ->assertStatus(401);

        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_guest_cannot_access_protected_endpoints(): void
    {
        $this->getJson('/api/dashboard')->assertStatus(401);
        $this->getJson('/api/products')->assertStatus(401);
    }
}
