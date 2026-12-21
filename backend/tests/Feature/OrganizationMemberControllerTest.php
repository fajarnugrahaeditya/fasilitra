<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OrganizationMemberControllerTest extends TestCase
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
            'slug' => 'organisasi-pengujian-' . uniqid(),
            'type' => 'company',
            'description' => 'Organisasi untuk pengujian.',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createMember(
        int $organizationId,
        User $user,
        string $role = 'staff',
        string $status = 'active',
        bool $isOwner = false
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

    public function test_administrator_can_list_active_and_inactive_members(): void
    {
        $owner = $this->createUser();
        $activeUser = $this->createUser();
        $inactiveUser = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $activeMemberId = $this->createMember(
            $organizationId,
            $activeUser,
            'staff'
        );

        $inactiveMemberId = $this->createMember(
            $organizationId,
            $inactiveUser,
            'technician',
            'inactive'
        );

        Sanctum::actingAs($owner);

        $this->getJson(
            "/api/organizations/{$organizationId}/members"
        )
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonFragment([
                'id' => $activeMemberId,
                'status' => 'active',
                'role' => 'staff',
            ])
            ->assertJsonFragment([
                'id' => $inactiveMemberId,
                'status' => 'inactive',
                'role' => 'technician',
            ]);
    }

    public function test_regular_member_can_only_see_active_members(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();
        $inactiveUser = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createMember(
            $organizationId,
            $staff,
            'staff'
        );

        $this->createMember(
            $organizationId,
            $inactiveUser,
            'technician',
            'inactive'
        );

        Sanctum::actingAs($staff);

        $this->getJson(
            "/api/organizations/{$organizationId}/members"
        )
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonMissing([
                'email' => $inactiveUser->email,
            ]);
    }

    public function test_non_member_cannot_list_organization_members(): void
    {
        $owner = $this->createUser();
        $outsider = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        Sanctum::actingAs($outsider);

        $this->getJson(
            "/api/organizations/{$organizationId}/members"
        )
            ->assertForbidden()
            ->assertJson([
                'message' => 'Anda bukan anggota aktif organisasi ini.',
            ]);
    }

    public function test_administrator_can_update_member_role(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $ownerMemberId = $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $targetMemberId = $this->createMember(
            $organizationId,
            $staff,
            'staff'
        );

        Sanctum::actingAs($owner);

        $this->patchJson(
            "/api/organizations/{$organizationId}/members/{$targetMemberId}",
            ['role' => 'technician']
        )
            ->assertOk()
            ->assertJsonPath('data.id', $targetMemberId)
            ->assertJsonPath('data.role', 'technician');

        $this->assertDatabaseHas('organization_members', [
            'id' => $targetMemberId,
            'role' => 'technician',
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'actor_member_id' => $ownerMemberId,
            'activity_type' => 'member_role_updated',
            'target_type' => 'organization_member',
            'target_id' => $targetMemberId,
        ]);
    }

    public function test_non_administrator_cannot_update_member_role(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();
        $anotherStaff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createMember($organizationId, $staff, 'staff');

        $targetMemberId = $this->createMember(
            $organizationId,
            $anotherStaff,
            'staff'
        );

        Sanctum::actingAs($staff);

        $this->patchJson(
            "/api/organizations/{$organizationId}/members/{$targetMemberId}",
            ['role' => 'technician']
        )
            ->assertForbidden();

        $this->assertDatabaseHas('organization_members', [
            'id' => $targetMemberId,
            'role' => 'staff',
        ]);
    }

    public function test_administrator_cannot_change_owner_role_or_status(): void
    {
        $owner = $this->createUser();
        $administrator = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $ownerMemberId = $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createMember(
            $organizationId,
            $administrator,
            'administrator'
        );

        Sanctum::actingAs($administrator);

        $this->patchJson(
            "/api/organizations/{$organizationId}/members/{$ownerMemberId}",
            ['role' => 'staff']
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Peran pemilik organisasi tidak dapat diubah.',
            ]);

        $this->patchJson(
            "/api/organizations/{$organizationId}/members/{$ownerMemberId}/status",
            ['status' => 'inactive']
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Status pemilik organisasi tidak dapat diubah.',
            ]);

        $this->assertDatabaseHas('organization_members', [
            'organization_id' => $organizationId,
            'user_id' => $owner->id,
            'role' => 'administrator',
            'is_owner' => true,
            'status' => 'active',
        ]);
    }

    public function test_administrator_can_deactivate_and_reactivate_member(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $ownerMemberId = $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $targetMemberId = $this->createMember(
            $organizationId,
            $staff,
            'staff'
        );

        Sanctum::actingAs($owner);

        $this->patchJson(
            "/api/organizations/{$organizationId}/members/{$targetMemberId}/status",
            ['status' => 'inactive']
        )
            ->assertOk()
            ->assertJsonPath('data.status', 'inactive');

        $this->assertDatabaseHas('organization_members', [
            'id' => $targetMemberId,
            'status' => 'inactive',
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'actor_member_id' => $ownerMemberId,
            'activity_type' => 'member_status_updated',
            'target_id' => $targetMemberId,
        ]);

        $this->patchJson(
            "/api/organizations/{$organizationId}/members/{$targetMemberId}/status",
            ['status' => 'active']
        )
            ->assertOk()
            ->assertJsonPath('data.status', 'active');

        $this->assertDatabaseHas('organization_members', [
            'id' => $targetMemberId,
            'status' => 'active',
        ]);

        $this->assertDatabaseCount('organization_activities', 2);
    }

    public function test_administrator_cannot_manage_member_from_another_organization(): void
    {
        $ownerA = $this->createUser();
        $ownerB = $this->createUser();
        $targetUser = $this->createUser();

        $organizationA = $this->createOrganization($ownerA);
        $organizationB = $this->createOrganization($ownerB);

        $this->createMember(
            $organizationA,
            $ownerA,
            'administrator',
            'active',
            true
        );

        $targetMemberId = $this->createMember(
            $organizationB,
            $targetUser,
            'staff'
        );

        Sanctum::actingAs($ownerA);

        $this->patchJson(
            "/api/organizations/{$organizationA}/members/{$targetMemberId}",
            ['role' => 'technician']
        )
            ->assertNotFound()
            ->assertJson([
                'message' => 'Anggota tidak ditemukan.',
            ]);

        $this->assertDatabaseHas('organization_members', [
            'id' => $targetMemberId,
            'organization_id' => $organizationB,
            'role' => 'staff',
        ]);
    }

    public function test_administrator_role_cannot_be_assigned_through_member_update(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMember(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $targetMemberId = $this->createMember(
            $organizationId,
            $staff,
            'staff'
        );

        Sanctum::actingAs($owner);

        $this->patchJson(
            "/api/organizations/{$organizationId}/members/{$targetMemberId}",
            ['role' => 'administrator']
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['role']);

        $this->assertDatabaseHas('organization_members', [
            'id' => $targetMemberId,
            'role' => 'staff',
        ]);
    }
}