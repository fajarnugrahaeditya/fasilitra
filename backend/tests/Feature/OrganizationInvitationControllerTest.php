<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OrganizationInvitationControllerTest extends TestCase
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
            'name' => 'Fasilitra Test',
            'slug' => 'fasilitra-test-' . $owner->id,
            'type' => 'company',
            'description' => 'Organisasi pengujian.',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createMembership(
        int $organizationId,
        User $user,
        string $role = 'administrator',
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

    private function createInvitation(
        int $organizationId,
        int $creatorMemberId,
        string $code = 'FASILITRA1234567',
        string $role = 'staff',
        int $maxUses = 1,
        int $usedCount = 0,
        ?string $expiresAt = null,
        ?string $revokedAt = null
    ): int {
        return DB::table('organization_invitations')->insertGetId([
            'organization_id' => $organizationId,
            'created_by_member_id' => $creatorMemberId,
            'code_hash' => hash('sha256', $code),
            'role' => $role,
            'max_uses' => $maxUses,
            'used_count' => $usedCount,
            'expires_at' => $expiresAt ?? now()->addDays(7),
            'revoked_at' => $revokedAt,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    public function test_administrator_can_create_invitation(): void
    {
        $owner = $this->createUser();
        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        Sanctum::actingAs($owner);

        $response = $this->postJson(
            "/api/organizations/{$organizationId}/invitations",
            [
                'role' => 'technician',
                'max_uses' => 5,
                'expires_at' => now()->addDays(7)->toISOString(),
            ]
        );

        $response
            ->assertCreated()
            ->assertJsonPath('message', 'Undangan berhasil dibuat.')
            ->assertJsonPath('data.role', 'technician')
            ->assertJsonPath('data.max_uses', 5)
            ->assertJsonPath('data.used_count', 0);

        $code = $response->json('data.code');

        $this->assertIsString($code);
        $this->assertSame(16, strlen($code));

        $this->assertDatabaseHas('organization_invitations', [
            'organization_id' => $organizationId,
            'created_by_member_id' => $memberId,
            'code_hash' => hash('sha256', $code),
            'role' => 'technician',
            'max_uses' => 5,
            'used_count' => 0,
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'invitation_created',
        ]);
    }

    public function test_non_administrator_cannot_create_invitation(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createMembership(
            $organizationId,
            $staff,
            'staff'
        );

        Sanctum::actingAs($staff);

        $response = $this->postJson(
            "/api/organizations/{$organizationId}/invitations",
            [
                'role' => 'staff',
                'max_uses' => 1,
                'expires_at' => now()->addDays(7)->toISOString(),
            ]
        );

        $response
            ->assertForbidden()
            ->assertJson([
                'message' => 'Akses ditolak. Administrator diperlukan.',
            ]);

        $this->assertDatabaseCount('organization_invitations', 0);
    }

    public function test_administrator_can_list_invitations(): void
    {
        $owner = $this->createUser();
        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createInvitation(
            $organizationId,
            $memberId
        );

        Sanctum::actingAs($owner);

        $this->getJson(
            "/api/organizations/{$organizationId}/invitations"
        )
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.role', 'staff')
            ->assertJsonPath('data.0.status', 'active')
            ->assertJsonMissingPath('data.0.code')
            ->assertJsonMissingPath('data.0.code_hash');
    }

    public function test_user_can_redeem_invitation_and_join_organization(): void
    {
        $owner = $this->createUser();
        $newMember = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $ownerMemberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createInvitation(
            $organizationId,
            $ownerMemberId,
            'FASILITRA1234567',
            'technician',
            2
        );

        Sanctum::actingAs($newMember);

        $response = $this->postJson(
            '/api/organization-invitations/join',
            [
                'code' => 'FASILITRA1234567',
            ]
        );

        $response
            ->assertCreated()
            ->assertJsonPath(
                'message',
                'Berhasil bergabung ke organisasi.'
            )
            ->assertJsonPath(
                'data.organization.id',
                $organizationId
            )
            ->assertJsonPath(
                'data.membership.role',
                'technician'
            )
            ->assertJsonPath(
                'data.membership.is_owner',
                false
            );

        $this->assertDatabaseHas('organization_members', [
            'organization_id' => $organizationId,
            'user_id' => $newMember->id,
            'role' => 'technician',
            'is_owner' => false,
            'status' => 'active',
        ]);

        $this->assertDatabaseHas('organization_invitations', [
            'organization_id' => $organizationId,
            'used_count' => 1,
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'member_joined',
        ]);
    }

    public function test_user_cannot_redeem_invalid_invitation_code(): void
    {
        $user = $this->createUser();

        Sanctum::actingAs($user);

        $this->postJson(
            '/api/organization-invitations/join',
            [
                'code' => 'INVALID123456789',
            ]
        )
            ->assertNotFound()
            ->assertJson([
                'message' => 'Kode undangan tidak valid.',
            ]);
    }

    public function test_expired_invitation_cannot_be_redeemed(): void
    {
        $owner = $this->createUser();
        $user = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createInvitation(
            $organizationId,
            $memberId,
            'FASILITRA1234567',
            'staff',
            1,
            0,
            now()->subDay()
        );

        Sanctum::actingAs($user);

        $this->postJson(
            '/api/organization-invitations/join',
            [
                'code' => 'FASILITRA1234567',
            ]
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Undangan sudah kedaluwarsa.',
            ]);

        $this->assertDatabaseCount('organization_members', 1);
    }

    public function test_invitation_usage_limit_is_enforced(): void
    {
        $owner = $this->createUser();
        $user = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createInvitation(
            $organizationId,
            $memberId,
            'FASILITRA1234567',
            'staff',
            1,
            1
        );

        Sanctum::actingAs($user);

        $this->postJson(
            '/api/organization-invitations/join',
            [
                'code' => 'FASILITRA1234567',
            ]
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Batas penggunaan undangan sudah tercapai.',
            ]);

        $this->assertDatabaseCount('organization_members', 1);
    }

    public function test_user_cannot_redeem_invitation_twice_for_same_organization(): void
    {
        $owner = $this->createUser();
        $user = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $ownerMemberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createMembership(
            $organizationId,
            $user,
            'staff'
        );

        $this->createInvitation(
            $organizationId,
            $ownerMemberId,
            'FASILITRA1234567',
            'technician',
            5
        );

        Sanctum::actingAs($user);

        $this->postJson(
            '/api/organization-invitations/join',
            [
                'code' => 'FASILITRA1234567',
            ]
        )
            ->assertStatus(409)
            ->assertJson([
                'message' => 'Anda sudah menjadi anggota organisasi ini.',
            ]);

        $this->assertDatabaseHas('organization_invitations', [
            'code_hash' => hash('sha256', 'FASILITRA1234567'),
            'used_count' => 0,
        ]);
    }

    public function test_invitation_cannot_grant_administrator_role(): void
    {
        $owner = $this->createUser();
        $organizationId = $this->createOrganization($owner);

        $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        Sanctum::actingAs($owner);

        $this->postJson(
            "/api/organizations/{$organizationId}/invitations",
            [
                'role' => 'administrator',
                'max_uses' => 1,
                'expires_at' => now()->addDays(7)->toISOString(),
            ]
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['role']);

        $this->assertDatabaseCount('organization_invitations', 0);
    }

    public function test_administrator_can_revoke_invitation(): void
    {
        $owner = $this->createUser();
        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $invitationId = $this->createInvitation(
            $organizationId,
            $memberId
        );

        Sanctum::actingAs($owner);

        $this->deleteJson(
            "/api/organizations/{$organizationId}/invitations/{$invitationId}"
        )
            ->assertOk()
            ->assertJsonPath(
                'message',
                'Undangan berhasil dicabut.'
            )
            ->assertJsonPath('data.id', $invitationId)
            ->assertJsonPath('data.status', 'revoked');

        $this->assertDatabaseHas('organization_invitations', [
            'id' => $invitationId,
            'organization_id' => $organizationId,
        ]);

        $invitation = DB::table('organization_invitations')
            ->where('id', $invitationId)
            ->first();

        $this->assertNotNull($invitation->revoked_at);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'invitation_revoked',
            'target_id' => $invitationId,
        ]);
    }

    public function test_non_administrator_cannot_revoke_invitation(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $ownerMemberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createMembership(
            $organizationId,
            $staff,
            'staff'
        );

        $invitationId = $this->createInvitation(
            $organizationId,
            $ownerMemberId
        );

        Sanctum::actingAs($staff);

        $this->deleteJson(
            "/api/organizations/{$organizationId}/invitations/{$invitationId}"
        )
            ->assertForbidden()
            ->assertJson([
                'message' => 'Akses ditolak. Administrator diperlukan.',
            ]);

        $this->assertDatabaseHas('organization_invitations', [
            'id' => $invitationId,
            'revoked_at' => null,
        ]);
    }

    public function test_administrator_cannot_revoke_invitation_from_another_organization(): void
    {
        $ownerA = $this->createUser();
        $ownerB = $this->createUser();

        $organizationA = $this->createOrganization($ownerA);
        $organizationB = $this->createOrganization($ownerB);

        $memberA = $this->createMembership(
            $organizationA,
            $ownerA,
            'administrator',
            'active',
            true
        );

        $memberB = $this->createMembership(
            $organizationB,
            $ownerB,
            'administrator',
            'active',
            true
        );

        $invitationId = $this->createInvitation(
            $organizationB,
            $memberB
        );

        Sanctum::actingAs($ownerA);

        $this->deleteJson(
            "/api/organizations/{$organizationA}/invitations/{$invitationId}"
        )
            ->assertNotFound()
            ->assertJson([
                'message' => 'Undangan tidak ditemukan.',
            ]);

        $this->assertDatabaseHas('organization_invitations', [
            'id' => $invitationId,
            'revoked_at' => null,
        ]);
    }

    public function test_already_revoked_invitation_cannot_be_revoked_again(): void
    {
        $owner = $this->createUser();
        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $invitationId = $this->createInvitation(
            $organizationId,
            $memberId,
            'FASILITRA1234567',
            'staff',
            1,
            0,
            null,
            now()->subMinute()
        );

        Sanctum::actingAs($owner);

        $this->deleteJson(
            "/api/organizations/{$organizationId}/invitations/{$invitationId}"
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Undangan sudah dicabut.',
            ]);
    }

    public function test_expired_invitation_cannot_be_revoked(): void
    {
        $owner = $this->createUser();
        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $invitationId = $this->createInvitation(
            $organizationId,
            $memberId,
            'FASILITRA1234567',
            'staff',
            1,
            0,
            now()->subDay()
        );

        Sanctum::actingAs($owner);

        $this->deleteJson(
            "/api/organizations/{$organizationId}/invitations/{$invitationId}"
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Undangan sudah kedaluwarsa.',
            ]);
    }

    public function test_fully_used_invitation_cannot_be_revoked(): void
    {
        $owner = $this->createUser();
        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $invitationId = $this->createInvitation(
            $organizationId,
            $memberId,
            'FASILITRA1234567',
            'staff',
            2,
            2
        );

        Sanctum::actingAs($owner);

        $this->deleteJson(
            "/api/organizations/{$organizationId}/invitations/{$invitationId}"
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Batas penggunaan undangan sudah tercapai.',
            ]);

        $this->assertDatabaseHas('organization_invitations', [
            'id' => $invitationId,
            'revoked_at' => null,
            'used_count' => 2,
        ]);
    }

    public function test_revoked_invitation_cannot_be_used_to_join_organization(): void
    {
        $owner = $this->createUser();
        $user = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $memberId = $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            'active',
            true
        );

        $this->createInvitation(
            $organizationId,
            $memberId,
            'FASILITRA1234567',
            'staff',
            1,
            0,
            null,
            now()->subMinute()
        );

        Sanctum::actingAs($user);

        $this->postJson(
            '/api/organization-invitations/join',
            [
                'code' => 'FASILITRA1234567',
            ]
        )
            ->assertUnprocessable()
            ->assertJson([
                'message' => 'Undangan sudah dicabut.',
            ]);

        $this->assertDatabaseCount('organization_members', 1);

        $this->assertDatabaseHas('organization_invitations', [
            'code_hash' => hash('sha256', 'FASILITRA1234567'),
            'used_count' => 0,
        ]);
    }

}

