<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportCategoryControllerTest extends TestCase
{
    use RefreshDatabase;

    private function createUser(): User
    {
        return User::factory()->create();
    }

    private function createOrganization(
        User $owner,
        bool $isActive = true
    ): int {
        return DB::table('organizations')->insertGetId([
            'created_by' => $owner->id,
            'name' => 'Organisasi Pengujian',
            'slug' => 'org-' . Str::lower(Str::random(10)),
            'type' => 'company',
            'is_active' => $isActive,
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
        return DB::table('report_categories')->insertGetId([
            'organization_id' => $organizationId,
            'name' => $name,
            'description' => null,
            'is_active' => $isActive,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    
public function test_administrator_can_view_active_and_inactive_report_categories(): void
{
    $user = $this->createUser();

    $organizationId = $this->createOrganization($user);

    $this->createMembership(
        $organizationId,
        $user,
        'administrator',
        true
    );

    $this->createCategory(
        $organizationId,
        'Elektronik'
    );

    $this->createCategory(
        $organizationId,
        'Bangunan',
        false
    );

    Sanctum::actingAs($user);

    $this->getJson(
        "/api/organizations/{$organizationId}/report-categories"
    )
        ->assertOk()
        ->assertJsonCount(2, 'data')
        ->assertJsonFragment([
            'name' => 'Elektronik',
            'is_active' => true,
        ])
        ->assertJsonFragment([
            'name' => 'Bangunan',
            'is_active' => false,
        ]);
}


    public function test_member_can_only_view_categories_from_own_organization(): void
    {
        $ownerA = $this->createUser();
        $ownerB = $this->createUser();

        $organizationA = $this->createOrganization($ownerA);
        $organizationB = $this->createOrganization($ownerB);

        $this->createMembership(
            $organizationA,
            $ownerA,
            'administrator',
            true
        );

        $this->createMembership(
            $organizationB,
            $ownerB,
            'administrator',
            true
        );

        $categoryA = $this->createCategory(
            $organizationA,
            'Kategori Organisasi A'
        );

        $this->createCategory(
            $organizationB,
            'Kategori Organisasi B'
        );

        Sanctum::actingAs($ownerA);

        $this->getJson(
            "/api/organizations/{$organizationA}/report-categories"
        )
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $categoryA)
            ->assertJsonMissing([
                'name' => 'Kategori Organisasi B',
            ]);
    }

    public function test_non_member_cannot_view_report_categories(): void
    {
        $owner = $this->createUser();
        $outsider = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            true
        );

        Sanctum::actingAs($outsider);

        $this->getJson(
            "/api/organizations/{$organizationId}/report-categories"
        )->assertForbidden();
    }

    public function test_inactive_member_cannot_view_report_categories(): void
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
            "/api/organizations/{$organizationId}/report-categories"
        )->assertForbidden();
    }

    public function test_member_cannot_view_categories_from_inactive_organization(): void
    {
        $owner = $this->createUser();

        $organizationId = $this->createOrganization(
            $owner,
            false
        );

        $this->createMembership(
            $organizationId,
            $owner,
            'administrator',
            true
        );

        Sanctum::actingAs($owner);

        $this->getJson(
            "/api/organizations/{$organizationId}/report-categories"
        )->assertForbidden();
    }

    public function test_unauthenticated_user_cannot_view_report_categories(): void
    {
        $owner = $this->createUser();

        $organizationId = $this->createOrganization($owner);

        $this->getJson(
            "/api/organizations/{$organizationId}/report-categories"
        )->assertUnauthorized();
    }
}