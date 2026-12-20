<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportDetailControllerTest extends TestCase
{
    use RefreshDatabase;

    private function createTestUser(): User
    {
        return User::factory()->create();
    }

    private function createOrganization(User $user, string $name): int
    {
        return DB::table('organizations')->insertGetId([
            'created_by' => $user->id,
            'name' => $name,
            'slug' => strtolower(str_replace(' ', '-', $name)),
            'type' => 'company',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createMembership(
        int $organizationId,
        User $user
    ): int {
        return DB::table('organization_members')->insertGetId([
            'organization_id' => $organizationId,
            'user_id' => $user->id,
            'role' => 'administrator',
            'is_owner' => true,
            'status' => 'active',
            'joined_at' => now(),
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createReportCategory(int $organizationId): int
    {
        return DB::table('report_categories')->insertGetId([
            'organization_id' => $organizationId,
            'name' => 'Kerusakan Fasilitas',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createReport(
        int $organizationId,
        int $memberId,
        int $categoryId
    ): int {
        return DB::table('reports')->insertGetId([
            'organization_id' => $organizationId,
            'created_by_member_id' => $memberId,
            'report_number' => 'RPT-000001',
            'category_id' => $categoryId,
            'title' => 'AC tidak berfungsi',
            'description' => 'AC di ruang rapat tidak dingin.',
            'priority' => 'high',
            'status' => 'pending',
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function createReportActivity(
        int $organizationId,
        int $reportId,
        int $memberId
    ): void {
        DB::table('report_activities')->insert([
            'organization_id' => $organizationId,
            'report_id' => $reportId,
            'actor_member_id' => $memberId,
            'activity_type' => 'report_created',
            'old_value' => null,
            'new_value' => json_encode([
                'report_number' => 'RPT-000001',
                'title' => 'AC tidak berfungsi',
                'priority' => 'high',
                'status' => 'pending',
            ]),
            'note' => 'Laporan dibuat.',
            'created_at' => now(),
        ]);
    }

    private function prepareOrganization(User $user): array
    {
        $organizationId = $this->createOrganization(
            $user,
            'Organisasi Pengujian'
        );

        $memberId = $this->createMembership(
            $organizationId,
            $user
        );

        $categoryId = $this->createReportCategory(
            $organizationId
        );

        return [
            'organization_id' => $organizationId,
            'member_id' => $memberId,
            'category_id' => $categoryId,
        ];
    }

    public function test_active_member_can_view_report_detail(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        $reportId = $this->createReport(
            $data['organization_id'],
            $data['member_id'],
            $data['category_id']
        );

        $this->createReportActivity(
            $data['organization_id'],
            $reportId,
            $data['member_id']
        );

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports/{$reportId}"
        );

        $response
            ->assertOk()
            ->assertJsonPath(
                'message',
                'Detail laporan berhasil diambil.'
            )
            ->assertJsonPath('data.id', $reportId)
            ->assertJsonPath('data.report_number', 'RPT-000001')
            ->assertJsonPath('data.title', 'AC tidak berfungsi')
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.priority', 'high')
            ->assertJsonPath(
                'data.category.name',
                'Kerusakan Fasilitas'
            )
            ->assertJsonPath(
                'data.activities.0.activity_type',
                'report_created'
            )
            ->assertJsonPath(
                'data.activities.0.note',
                'Laporan dibuat.'
            )
            ->assertJsonPath(
                'data.activities.0.actor.user.name',
                $user->name
            );
    }

    public function test_non_member_cannot_view_report_detail(): void
    {
        $owner = $this->createTestUser();
        $outsider = $this->createTestUser();

        $data = $this->prepareOrganization($owner);

        $reportId = $this->createReport(
            $data['organization_id'],
            $data['member_id'],
            $data['category_id']
        );

        Sanctum::actingAs($outsider);

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports/{$reportId}"
        );

        $response
            ->assertForbidden()
            ->assertJsonPath(
                'message',
                'Anda bukan anggota aktif organisasi ini.'
            );
    }

    public function test_report_from_another_organization_returns_404(): void
    {
        $user = $this->createTestUser();

        $first = $this->prepareOrganization($user);

        $secondOrganizationId = $this->createOrganization(
            $user,
            'Organisasi Kedua'
        );

        $secondMemberId = $this->createMembership(
            $secondOrganizationId,
            $user
        );

        $secondCategoryId = $this->createReportCategory(
            $secondOrganizationId
        );

        $secondReportId = $this->createReport(
            $secondOrganizationId,
            $secondMemberId,
            $secondCategoryId
        );

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$first['organization_id']}/reports/{$secondReportId}"
        );

        $response->assertNotFound();
    }

    public function test_nonexistent_report_returns_404(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports/99999"
        );

        $response->assertNotFound();
    }
}
