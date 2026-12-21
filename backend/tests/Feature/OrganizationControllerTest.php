<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OrganizationControllerTest extends TestCase
{
    use RefreshDatabase;

    /**
     * Membuat user untuk kebutuhan pengujian.
     */
    private function createTestUser(): User
    {
        return User::factory()->create();
    }

    /**
     * Membuat organisasi pengujian.
     */
    private function createOrganization(
        User $user,
        string $name,
        ?string $slug = null
    ): int {
        return DB::table('organizations')->insertGetId([
            'created_by' => $user->id,
            'name' => $name,
            'slug' => $slug ?? strtolower(str_replace(' ', '-', $name)),
            'type' => 'company',
            'description' => 'Organisasi untuk pengujian.',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    /**
     * Membuat membership organisasi.
     */
    private function createMembership(
        int $organizationId,
        User $user,
        string $status = 'active'
    ): int {
        return DB::table('organization_members')->insertGetId([
            'organization_id' => $organizationId,
            'user_id' => $user->id,
            'role' => 'administrator',
            'is_owner' => true,
            'status' => $status,
            'joined_at' => now(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    /**
     * Payload organisasi valid.
     */
    private function validOrganizationPayload(): array
    {
        return [
            'name' => 'Fasilitas Kampus',
            'type' => 'campus',
            'description' => 'Pengelolaan fasilitas kampus.',
        ];
    }

    /**
     * User dapat membuat organisasi baru.
     * Pembuat otomatis menjadi administrator dan Owner.
     */
    public function test_user_can_create_organization_and_become_owner(): void
    {
        $user = $this->createTestUser();

        Sanctum::actingAs($user);

        $response = $this->postJson(
            '/api/organizations',
            $this->validOrganizationPayload()
        );

        $response
            ->assertCreated()
            ->assertJsonPath('message', 'Organisasi berhasil dibuat.')
            ->assertJsonPath('data.name', 'Fasilitas Kampus')
            ->assertJsonPath('data.slug', 'fasilitas-kampus')
            ->assertJsonPath('data.type', 'campus')
            ->assertJsonPath('data.role', 'administrator')
            ->assertJsonPath('data.is_owner', true);

        $organizationId = $response->json('data.id');

        $this->assertDatabaseHas('organizations', [
            'id' => $organizationId,
            'created_by' => $user->id,
            'name' => 'Fasilitas Kampus',
            'slug' => 'fasilitas-kampus',
            'type' => 'campus',
            'is_active' => true,
        ]);

        $this->assertDatabaseHas('organization_members', [
            'organization_id' => $organizationId,
            'user_id' => $user->id,
            'role' => 'administrator',
            'is_owner' => true,
            'status' => 'active',
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'organization_created',
            'target_type' => 'organization',
            'target_id' => $organizationId,
            'note' => 'Organisasi berhasil dibuat.',
        ]);
    }

    /**
     * Slug organisasi harus unik.
     */
    public function test_organization_slug_is_unique(): void
    {
        $user = $this->createTestUser();

        $this->createOrganization(
            $user,
            'Fasilitas Kampus',
            'fasilitas-kampus'
        );

        Sanctum::actingAs($user);

        $response = $this->postJson(
            '/api/organizations',
            $this->validOrganizationPayload()
        );

        $response
            ->assertCreated()
            ->assertJsonPath('data.slug', 'fasilitas-kampus-2');

        $this->assertDatabaseHas('organizations', [
            'slug' => 'fasilitas-kampus-2',
            'name' => 'Fasilitas Kampus',
        ]);
    }

    /**
     * User dapat melihat daftar organisasi yang diikuti secara aktif.
     */
    public function test_user_can_list_active_organizations(): void
    {
        $user = $this->createTestUser();

        $activeOrganizationId = $this->createOrganization(
            $user,
            'Organisasi Aktif'
        );

        $inactiveOrganizationId = $this->createOrganization(
            $user,
            'Organisasi Tidak Aktif'
        );

        $this->createMembership(
            $activeOrganizationId,
            $user,
            'active'
        );

        $this->createMembership(
            $inactiveOrganizationId,
            $user,
            'inactive'
        );

        Sanctum::actingAs($user);

        $response = $this->getJson('/api/organizations');

        $response
            ->assertOk()
            ->assertJsonPath('message', 'Daftar organisasi berhasil diambil.')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $activeOrganizationId)
            ->assertJsonPath('data.0.role', 'administrator')
            ->assertJsonPath('data.0.is_owner', true);
    }

    /**
     * User dapat melihat detail organisasi miliknya.
     */
    public function test_active_member_can_view_organization_detail(): void
    {
        $user = $this->createTestUser();

        $organizationId = $this->createOrganization(
            $user,
            'Organisasi Detail'
        );

        $this->createMembership($organizationId, $user);

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$organizationId}"
        );

        $response
            ->assertOk()
            ->assertJsonPath(
                'message',
                'Detail organisasi berhasil diambil.'
            )
            ->assertJsonPath('data.id', $organizationId)
            ->assertJsonPath('data.name', 'Organisasi Detail')
            ->assertJsonPath('data.role', 'administrator')
            ->assertJsonPath('data.is_owner', true);
    }

    /**
     * User yang bukan anggota tidak dapat melihat detail organisasi.
     */
    public function test_non_member_cannot_view_organization_detail(): void
    {
        $owner = $this->createTestUser();
        $outsider = $this->createTestUser();

        $organizationId = $this->createOrganization(
            $owner,
            'Organisasi Privat'
        );

        $this->createMembership($organizationId, $owner);

        Sanctum::actingAs($outsider);

        $response = $this->getJson(
            "/api/organizations/{$organizationId}"
        );

        $response
            ->assertNotFound()
            ->assertJson([
                'message' => 'Organisasi tidak ditemukan atau akses ditolak.',
            ]);
    }

    /**
     * Membership tidak aktif tidak dapat melihat detail organisasi.
     */
    public function test_inactive_member_cannot_view_organization_detail(): void
    {
        $user = $this->createTestUser();

        $organizationId = $this->createOrganization(
            $user,
            'Organisasi Nonaktif'
        );

        $this->createMembership(
            $organizationId,
            $user,
            'inactive'
        );

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$organizationId}"
        );

        $response
            ->assertNotFound()
            ->assertJson([
                'message' => 'Organisasi tidak ditemukan atau akses ditolak.',
            ]);
    }

    /**
     * Data organisasi wajib valid.
     */
    public function test_invalid_organization_data_is_rejected(): void
    {
        $user = $this->createTestUser();

        Sanctum::actingAs($user);

        $response = $this->postJson('/api/organizations', [
            'name' => '',
            'type' => 'invalid_type',
            'description' => 'Pengujian.',
        ]);

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'name',
                'type',
            ]);

        $this->assertDatabaseCount('organizations', 0);
        $this->assertDatabaseCount('organization_members', 0);
        $this->assertDatabaseCount('organization_activities', 0);
    }

    /**
     * Organisasi yang dinonaktifkan tidak dapat diakses.
     */
    public function test_inactive_organization_cannot_be_viewed(): void
    {
        $user = $this->createTestUser();

        $organizationId = $this->createOrganization(
            $user,
            'Organisasi Dinonaktifkan'
        );

        $this->createMembership($organizationId, $user);

        DB::table('organizations')
            ->where('id', $organizationId)
            ->update([
                'is_active' => false,
            ]);

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$organizationId}"
        );

        $response
            ->assertNotFound()
            ->assertJson([
                'message' => 'Organisasi tidak ditemukan atau akses ditolak.',
            ]);
    }
}
