<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FacilityControllerTest extends TestCase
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

    private function createCategory(
        int $organizationId,
        string $name = 'Elektronik',
        bool $isActive = true
    ): int {
        return DB::table('facility_categories')->insertGetId([
            'organization_id' => $organizationId,
            'name' => $name,
            'description' => null,
            'is_active' => $isActive,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createLocation(
        int $organizationId,
        string $name = 'Gedung A',
        bool $isActive = true
    ): int {
        return DB::table('locations')->insertGetId([
            'organization_id' => $organizationId,
            'parent_id' => null,
            'name' => $name,
            'description' => null,
            'is_active' => $isActive,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createFacility(
        int $organizationId,
        int $categoryId,
        string $code = 'FAS-001',
        ?int $locationId = null,
        bool $isActive = true
    ): int {
        return DB::table('facilities')->insertGetId([
            'organization_id' => $organizationId,
            'facility_category_id' => $categoryId,
            'location_id' => $locationId,
            'code' => $code,
            'name' => 'Komputer',
            'description' => null,
            'condition' => 'good',
            'is_active' => $isActive,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    public function test_administrator_can_create_facility(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId);
        $locationId = $this->createLocation($organizationId);

        Sanctum::actingAs($user);

        $this->postJson(
            "/api/organizations/{$organizationId}/facilities",
            [
                'facility_category_id' => $categoryId,
                'location_id' => $locationId,
                'code' => 'FAS-001',
                'name' => 'Komputer Kasir',
                'condition' => 'good',
            ]
        )
            ->assertCreated()
            ->assertJsonPath('data.code', 'FAS-001')
            ->assertJsonPath('data.name', 'Komputer Kasir')
            ->assertJsonPath('data.category.id', $categoryId)
            ->assertJsonPath('data.location.id', $locationId);

        $this->assertDatabaseHas('facilities', [
            'organization_id' => $organizationId,
            'code' => 'FAS-001',
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'facility_created',
            'target_type' => 'facility',
        ]);
    }

    public function test_staff_can_only_view_active_facilities(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership($organizationId, $owner, 'administrator', true);
        $this->createMembership($organizationId, $staff, 'staff');

        $categoryId = $this->createCategory($organizationId);

        $activeId = $this->createFacility(
            $organizationId,
            $categoryId,
            'FAS-001'
        );

        $this->createFacility(
            $organizationId,
            $categoryId,
            'FAS-002',
            null,
            false
        );

        Sanctum::actingAs($staff);

        $this->getJson(
            "/api/organizations/{$organizationId}/facilities"
        )
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $activeId);
    }

    public function test_staff_cannot_create_facility(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership($organizationId, $owner, 'administrator', true);
        $this->createMembership($organizationId, $staff, 'staff');

        $categoryId = $this->createCategory($organizationId);

        Sanctum::actingAs($staff);

        $this->postJson(
            "/api/organizations/{$organizationId}/facilities",
            [
                'facility_category_id' => $categoryId,
                'code' => 'FAS-001',
                'name' => 'Komputer',
            ]
        )->assertForbidden();

        $this->assertDatabaseCount('facilities', 0);
    }

    public function test_administrator_can_update_facility(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId);
        $facilityId = $this->createFacility($organizationId, $categoryId);

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/facilities/{$facilityId}",
            [
                'name' => 'Komputer Admin',
                'condition' => 'needs_repair',
            ]
        )
            ->assertOk()
            ->assertJsonPath('data.name', 'Komputer Admin')
            ->assertJsonPath('data.condition', 'needs_repair');

        $this->assertDatabaseHas('facilities', [
            'id' => $facilityId,
            'name' => 'Komputer Admin',
            'condition' => 'needs_repair',
        ]);
    }

    public function test_facility_cannot_use_category_from_another_organization(): void
    {
        $ownerOne = $this->createUser();
        $ownerTwo = $this->createUser();

        $organizationOne = $this->createOrganization($ownerOne);
        $organizationTwo = $this->createOrganization($ownerTwo);

        $this->createMembership($organizationOne, $ownerOne, 'administrator', true);
        $this->createMembership($organizationTwo, $ownerTwo, 'administrator', true);

        $foreignCategoryId = $this->createCategory($organizationTwo);

        Sanctum::actingAs($ownerOne);

        $this->postJson(
            "/api/organizations/{$organizationOne}/facilities",
            [
                'facility_category_id' => $foreignCategoryId,
                'code' => 'FAS-001',
                'name' => 'Komputer',
            ]
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors('facility_category_id');

        $this->assertDatabaseCount('facilities', 0);
    }

    public function test_facility_cannot_use_inactive_location(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId);
        $locationId = $this->createLocation($organizationId, 'Gudang', false);

        Sanctum::actingAs($user);

        $this->postJson(
            "/api/organizations/{$organizationId}/facilities",
            [
                'facility_category_id' => $categoryId,
                'location_id' => $locationId,
                'code' => 'FAS-001',
                'name' => 'Komputer',
            ]
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors('location_id');
    }

    public function test_facility_code_must_be_unique_per_organization(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId);
        $this->createFacility($organizationId, $categoryId, 'FAS-001');

        Sanctum::actingAs($user);

        $this->postJson(
            "/api/organizations/{$organizationId}/facilities",
            [
                'facility_category_id' => $categoryId,
                'code' => 'FAS-001',
                'name' => 'Komputer Kedua',
            ]
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors('code');
    }

    public function test_administrator_can_deactivate_and_reactivate_facility(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId);
        $facilityId = $this->createFacility($organizationId, $categoryId);

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/facilities/{$facilityId}/status",
            ['status' => 'inactive']
        )
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        $this->patchJson(
            "/api/organizations/{$organizationId}/facilities/{$facilityId}/status",
            ['status' => 'active']
        )
            ->assertOk()
            ->assertJsonPath('data.is_active', true);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'facility_status_updated',
            'target_id' => $facilityId,
        ]);
    }

    public function test_facility_cannot_be_reactivated_when_category_is_inactive(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId, 'Elektronik', false);
        $facilityId = $this->createFacility(
            $organizationId,
            $categoryId,
            'FAS-001',
            null,
            false
        );

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/facilities/{$facilityId}/status",
            ['status' => 'active']
        )->assertUnprocessable();

        $this->assertDatabaseHas('facilities', [
            'id' => $facilityId,
            'is_active' => false,
        ]);
    }

    public function test_inactive_member_cannot_access_facilities(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership($organizationId, $owner, 'administrator', true);
        $this->createMembership(
            $organizationId,
            $staff,
            'staff',
            false,
            'inactive'
        );

        Sanctum::actingAs($staff);

        $this->getJson(
            "/api/organizations/{$organizationId}/facilities"
        )->assertForbidden();
    }
}