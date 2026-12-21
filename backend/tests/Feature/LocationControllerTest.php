<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LocationControllerTest extends TestCase
{
    use RefreshDatabase;

    private function createUser(): User
    {
        return User::factory()->create();
    }

    private function createOrganization(User $owner): int
    {
        return DB::table('organizations')->insertGetId([
            'created_by' => $owner->id,
            'name' => 'Organisasi Pengujian',
            'slug' => 'org-' . Str::lower(Str::random(10)),
            'type' => 'company',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createMembership(
        int $organizationId,
        User $user,
        string $role = 'administrator',
        bool $isOwner = false,
        string $status = 'active'
    ): int {
        return DB::table('organization_members')->insertGetId([
            'organization_id' => $organizationId,
            'user_id' => $user->id,
            'role' => $role,
            'is_owner' => $isOwner,
            'status' => $status,
            'joined_at' => now(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createLocation(
        int $organizationId,
        string $name,
        ?int $parentId = null,
        bool $isActive = true
    ): int {
        return DB::table('locations')->insertGetId([
            'organization_id' => $organizationId,
            'parent_id' => $parentId,
            'name' => $name,
            'description' => null,
            'is_active' => $isActive,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    /**
     * Administrator dapat membuat lokasi bertingkat.
     */
    public function test_administrator_can_create_root_and_nested_location(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership(
            $organizationId,
            $user,
            'administrator',
            true
        );

        Sanctum::actingAs($user);

        $rootResponse = $this->postJson(
            "/api/organizations/{$organizationId}/locations",
            [
                'name' => 'Gedung A',
                'description' => 'Gedung utama.',
            ]
        );

        $rootResponse
            ->assertCreated()
            ->assertJsonPath('data.name', 'Gedung A')
            ->assertJsonPath('data.parent_id', null);

        $rootId = $rootResponse->json('data.id');

        $childResponse = $this->postJson(
            "/api/organizations/{$organizationId}/locations",
            [
                'name' => 'Lantai 1',
                'parent_id' => $rootId,
            ]
        );

        $childResponse
            ->assertCreated()
            ->assertJsonPath('data.name', 'Lantai 1')
            ->assertJsonPath('data.parent_id', $rootId);

        $this->assertDatabaseCount('locations', 2);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'location_created',
            'target_type' => 'location',
        ]);
    }

    /**
     * Anggota biasa hanya melihat lokasi aktif.
     */
    public function test_staff_can_only_view_active_locations(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            true
        );

        $this->createMembership(
            $organizationId,
            $staff,
            'staff'
        );

        $activeLocationId = $this->createLocation(
            $organizationId,
            'Gedung Aktif'
        );

        $this->createLocation(
            $organizationId,
            'Gedung Nonaktif',
            null,
            false
        );

        Sanctum::actingAs($staff);

        $this->getJson(
            "/api/organizations/{$organizationId}/locations"
        )
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $activeLocationId);
    }

    /**
     * Staff tidak dapat membuat lokasi.
     */
    public function test_staff_cannot_create_location(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            true
        );

        $this->createMembership(
            $organizationId,
            $staff,
            'staff'
        );

        Sanctum::actingAs($staff);

        $this->postJson(
            "/api/organizations/{$organizationId}/locations",
            [
                'name' => 'Gedung Baru',
            ]
        )->assertForbidden();

        $this->assertDatabaseCount('locations', 0);
    }

    /**
     * Administrator dapat memperbarui lokasi.
     */
    public function test_administrator_can_update_location(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership(
            $organizationId,
            $user,
            'administrator',
            true
        );

        $locationId = $this->createLocation(
            $organizationId,
            'Gedung Lama'
        );

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/locations/{$locationId}",
            [
                'name' => 'Gedung Baru',
                'description' => 'Gedung hasil pembaruan.',
            ]
        )
            ->assertOk()
            ->assertJsonPath('data.name', 'Gedung Baru');

        $this->assertDatabaseHas('locations', [
            'id' => $locationId,
            'organization_id' => $organizationId,
            'name' => 'Gedung Baru',
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'location_updated',
            'target_id' => $locationId,
        ]);
    }

    /**
     * Parent dari organisasi lain tidak boleh digunakan.
     */
    public function test_location_cannot_use_parent_from_another_organization(): void
    {
        $ownerOne = $this->createUser();
        $ownerTwo = $this->createUser();

        $organizationOne = $this->createOrganization($ownerOne);
        $organizationTwo = $this->createOrganization($ownerTwo);

        $this->createMembership(
            $organizationOne,
            $ownerOne,
            'administrator',
            true
        );

        $this->createMembership(
            $organizationTwo,
            $ownerTwo,
            'administrator',
            true
        );

        $foreignParentId = $this->createLocation(
            $organizationTwo,
            'Gedung Organisasi Kedua'
        );

        Sanctum::actingAs($ownerOne);

        $this->postJson(
            "/api/organizations/{$organizationOne}/locations",
            [
                'name' => 'Lantai 1',
                'parent_id' => $foreignParentId,
            ]
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors('parent_id');

        $this->assertDatabaseCount('locations', 1);
    }

    /**
     * Hierarki lokasi tidak boleh membentuk siklus.
     */
    public function test_location_hierarchy_cannot_create_cycle(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership(
            $organizationId,
            $user,
            'administrator',
            true
        );

        $rootId = $this->createLocation(
            $organizationId,
            'Gedung A'
        );

        $childId = $this->createLocation(
            $organizationId,
            'Lantai 1',
            $rootId
        );

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/locations/{$rootId}",
            [
                'parent_id' => $childId,
            ]
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors('parent_id');

        $this->assertDatabaseHas('locations', [
            'id' => $rootId,
            'parent_id' => null,
        ]);
    }

    /**
     * Lokasi dengan anak aktif tidak boleh dinonaktifkan.
     */
    public function test_location_with_active_children_cannot_be_deactivated(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership(
            $organizationId,
            $user,
            'administrator',
            true
        );

        $rootId = $this->createLocation(
            $organizationId,
            'Gedung A'
        );

        $this->createLocation(
            $organizationId,
            'Lantai 1',
            $rootId
        );

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/locations/{$rootId}/status",
            [
                'status' => 'inactive',
            ]
        )->assertUnprocessable();

        $this->assertDatabaseHas('locations', [
            'id' => $rootId,
            'is_active' => true,
        ]);
    }

    /**
     * Administrator dapat menonaktifkan dan mengaktifkan lokasi.
     */
    public function test_administrator_can_deactivate_and_reactivate_location(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership(
            $organizationId,
            $user,
            'administrator',
            true
        );

        $locationId = $this->createLocation(
            $organizationId,
            'Gedung A'
        );

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/locations/{$locationId}/status",
            [
                'status' => 'inactive',
            ]
        )
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        $this->patchJson(
            "/api/organizations/{$organizationId}/locations/{$locationId}/status",
            [
                'status' => 'active',
            ]
        )
            ->assertOk()
            ->assertJsonPath('data.is_active', true);

        $this->assertDatabaseHas('locations', [
            'id' => $locationId,
            'is_active' => true,
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'location_status_updated',
            'target_id' => $locationId,
        ]);
    }

    /**
     * Anggota nonaktif tidak dapat mengakses lokasi organisasi.
     */
    public function test_inactive_member_cannot_access_locations(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            true
        );

        $this->createMembership(
            $organizationId,
            $staff,
            'staff',
            false,
            'inactive'
        );

        Sanctum::actingAs($staff);

        $this->getJson(
            "/api/organizations/{$organizationId}/locations"
        )->assertForbidden();
    }
}
