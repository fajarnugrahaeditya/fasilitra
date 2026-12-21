<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FacilityCategoryControllerTest extends TestCase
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
        string $name,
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

    public function test_administrator_can_create_category(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        Sanctum::actingAs($user);

        $this->postJson(
            "/api/organizations/{$organizationId}/facility-categories",
            [
                'name' => 'Elektronik',
                'description' => 'Peralatan elektronik.',
            ]
        )
            ->assertCreated()
            ->assertJsonPath('data.name', 'Elektronik')
            ->assertJsonPath('data.is_active', true);

        $this->assertDatabaseHas('facility_categories', [
            'organization_id' => $organizationId,
            'name' => 'Elektronik',
        ]);

        $this->assertDatabaseHas('organization_activities', [
            'organization_id' => $organizationId,
            'activity_type' => 'facility_category_created',
            'target_type' => 'facility_category',
        ]);
    }

    public function test_staff_can_only_view_active_categories(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership($organizationId, $owner, 'administrator', true);
        $this->createMembership($organizationId, $staff, 'staff');

        $activeId = $this->createCategory($organizationId, 'Elektronik');
        $this->createCategory($organizationId, 'Mebel', false);

        Sanctum::actingAs($staff);

        $this->getJson(
            "/api/organizations/{$organizationId}/facility-categories"
        )
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $activeId);
    }

    public function test_staff_cannot_create_category(): void
    {
        $owner = $this->createUser();
        $staff = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership($organizationId, $owner, 'administrator', true);
        $this->createMembership($organizationId, $staff, 'staff');

        Sanctum::actingAs($staff);

        $this->postJson(
            "/api/organizations/{$organizationId}/facility-categories",
            ['name' => 'Elektronik']
        )->assertForbidden();

        $this->assertDatabaseCount('facility_categories', 0);
    }

    public function test_administrator_can_update_category(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId, 'Elektronik');

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/facility-categories/{$categoryId}",
            ['name' => 'Peralatan Elektronik']
        )
            ->assertOk()
            ->assertJsonPath('data.name', 'Peralatan Elektronik');

        $this->assertDatabaseHas('facility_categories', [
            'id' => $categoryId,
            'name' => 'Peralatan Elektronik',
        ]);
    }

    public function test_category_with_active_facilities_cannot_be_deactivated(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);

        $categoryId = $this->createCategory($organizationId, 'Elektronik');

        DB::table('facilities')->insert([
            'organization_id' => $organizationId,
            'facility_category_id' => $categoryId,
            'location_id' => null,
            'code' => 'FAS-001',
            'name' => 'Komputer',
            'description' => null,
            'condition' => 'good',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        Sanctum::actingAs($user);

        $this->patchJson(
            "/api/organizations/{$organizationId}/facility-categories/{$categoryId}/status",
            ['status' => 'inactive']
        )->assertUnprocessable();

        $this->assertDatabaseHas('facility_categories', [
            'id' => $categoryId,
            'is_active' => true,
        ]);
    }

    public function test_category_name_must_be_unique_per_organization(): void
    {
        $user = $this->createUser();
        $organizationId = $this->createOrganization($user);

        $this->createMembership($organizationId, $user, 'administrator', true);
        $this->createCategory($organizationId, 'Elektronik');

        Sanctum::actingAs($user);

        $this->postJson(
            "/api/organizations/{$organizationId}/facility-categories",
            ['name' => 'Elektronik']
        )
            ->assertUnprocessable()
            ->assertJsonValidationErrors('name');
    }

    public function test_inactive_member_cannot_access_categories(): void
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
            "/api/organizations/{$organizationId}/facility-categories"
        )->assertForbidden();
    }
}