<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportListControllerTest extends TestCase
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
        int $categoryId,
        int $number,
        string $status = 'pending',
        string $priority = 'medium'
    ): int {
        return DB::table('reports')->insertGetId([
            'organization_id' => $organizationId,
            'created_by_member_id' => $memberId,
            'report_number' => sprintf('RPT-%06d', $number),
            'category_id' => $categoryId,
            'title' => "Laporan Pengujian {$number}",
            'description' => "Deskripsi laporan pengujian {$number}",
            'priority' => $priority,
            'status' => $status,
            'created_at' => now(),
            'updated_at' => now(),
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

    public function test_active_member_can_view_organization_reports(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $this->createReport(
            $data['organization_id'],
            $data['member_id'],
            $data['category_id'],
            1
        );

        $this->createReport(
            $data['organization_id'],
            $data['member_id'],
            $data['category_id'],
            2
        );

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports"
        );

        $response
            ->assertOk()
            ->assertJsonPath(
                'message',
                'Daftar laporan berhasil diambil.'
            )
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.total', 2);
    }

    public function test_non_member_cannot_view_organization_reports(): void
    {
        $owner = $this->createTestUser();
        $outsider = $this->createTestUser();

        $data = $this->prepareOrganization($owner);

        Sanctum::actingAs($outsider);

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports"
        );

        $response
            ->assertForbidden()
            ->assertJsonPath(
                'message',
                'Anda bukan anggota aktif organisasi ini.'
            );
    }

    public function test_member_can_only_view_reports_from_own_organization(): void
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

        $this->createReport(
            $first['organization_id'],
            $first['member_id'],
            $first['category_id'],
            1
        );

        $this->createReport(
            $secondOrganizationId,
            $secondMemberId,
            $secondCategoryId,
            1
        );

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$first['organization_id']}/reports"
        );

        $response
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.report_number', 'RPT-000001');
    }

    public function test_reports_can_be_filtered_by_status_and_priority(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        $this->createReport(
            $data['organization_id'],
            $data['member_id'],
            $data['category_id'],
            1,
            'pending',
            'high'
        );

        $this->createReport(
            $data['organization_id'],
            $data['member_id'],
            $data['category_id'],
            2,
            'completed',
            'low'
        );

        $this->createReport(
            $data['organization_id'],
            $data['member_id'],
            $data['category_id'],
            3,
            'pending',
            'medium'
        );

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports"
            . '?status=pending&priority=high'
        );

        $response
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.report_number', 'RPT-000001');
    }

    public function test_reports_support_pagination(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        for ($number = 1; $number <= 17; $number++) {
            $this->createReport(
                $data['organization_id'],
                $data['member_id'],
                $data['category_id'],
                $number
            );
        }

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports"
            . '?per_page=5&page=2'
        );

        $response
            ->assertOk()
            ->assertJsonCount(5, 'data')
            ->assertJsonPath('meta.current_page', 2)
            ->assertJsonPath('meta.last_page', 4)
            ->assertJsonPath('meta.per_page', 5)
            ->assertJsonPath('meta.total', 17);
    }

    public function test_invalid_report_filters_are_rejected(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $response = $this->getJson(
            "/api/organizations/{$data['organization_id']}/reports"
            . '?status=invalid&priority=urgent&per_page=200'
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'status',
                'priority',
                'per_page',
            ]);
    }
}
