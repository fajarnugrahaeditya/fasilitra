<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportControllerTest extends TestCase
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

    /**
     * Membuat membership aktif dalam organisasi.
     */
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

    /**
     * Membuat kategori laporan dalam organisasi.
     */
    private function createReportCategory(int $organizationId): int
    {
        return DB::table('report_categories')->insertGetId([
            'organization_id' => $organizationId,
            'name' => 'Kerusakan Fasilitas',
            'description' => 'Kategori pengujian laporan.',
            'is_active' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    /**
     * Menyiapkan organisasi, anggota, dan kategori.
     */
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

    /**
     * Membuat payload laporan valid.
     */
    private function validReportPayload(int $categoryId): array
    {
        return [
            'category_id' => $categoryId,
            'title' => 'AC Ruang Meeting Tidak Dingin',
            'description' => 'AC tidak menghasilkan udara dingin.',
            'priority' => 'high',
        ];
    }

    /**
     * Anggota aktif dapat membuat laporan.
     * Aktivitas pembuatan laporan juga harus tercatat.
     */
    public function test_active_member_can_create_report(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            $this->validReportPayload($data['category_id'])
        );

        $response
            ->assertCreated()
            ->assertJsonPath('data.report_number', 'RPT-000001')
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.priority', 'high');

        $this->assertDatabaseHas('reports', [
            'organization_id' => $data['organization_id'],
            'created_by_member_id' => $data['member_id'],
            'category_id' => $data['category_id'],
            'report_number' => 'RPT-000001',
        ]);

        $this->assertDatabaseHas('organization_report_sequences', [
            'organization_id' => $data['organization_id'],
            'last_number' => 1,
        ]);

        $reportId = DB::table('reports')
            ->where('organization_id', $data['organization_id'])
            ->where('report_number', 'RPT-000001')
            ->value('id');

        $this->assertDatabaseHas('report_activities', [
            'organization_id' => $data['organization_id'],
            'report_id' => $reportId,
            'actor_member_id' => $data['member_id'],
            'activity_type' => 'report_created',
            'note' => 'Laporan dibuat.',
        ]);
    }

    /**
     * Nomor laporan bertambah secara berurutan.
     */
    public function test_report_numbers_increment_sequentially(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $firstResponse = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            $this->validReportPayload($data['category_id'])
        );

        $firstResponse
            ->assertCreated()
            ->assertJsonPath('data.report_number', 'RPT-000001');

        $secondPayload = $this->validReportPayload(
            $data['category_id']
        );

        $secondPayload['title'] = 'Lampu Koridor Mati';

        $secondResponse = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            $secondPayload
        );

        $secondResponse
            ->assertCreated()
            ->assertJsonPath('data.report_number', 'RPT-000002');

        $this->assertDatabaseCount('reports', 2);

        $this->assertDatabaseHas('organization_report_sequences', [
            'organization_id' => $data['organization_id'],
            'last_number' => 2,
        ]);
    }

    /**
     * Pengguna yang bukan anggota organisasi mendapat HTTP 403.
     */
    public function test_non_member_cannot_create_report(): void
    {
        $owner = $this->createTestUser();
        $outsider = $this->createTestUser();

        $data = $this->prepareOrganization($owner);

        Sanctum::actingAs($outsider);

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            $this->validReportPayload($data['category_id'])
        );

        $response
            ->assertForbidden()
            ->assertJson([
                'message' => 'Anda bukan anggota aktif organisasi ini.',
            ]);

        $this->assertDatabaseCount('reports', 0);

        $this->assertDatabaseMissing('organization_report_sequences', [
            'organization_id' => $data['organization_id'],
        ]);
    }

    /**
     * Kategori dari organisasi lain tidak dapat digunakan.
     */
    public function test_member_cannot_use_category_from_another_organization(): void
    {
        $userOne = $this->createTestUser();
        $userTwo = $this->createTestUser();

        $organizationOne = $this->prepareOrganization($userOne);

        $organizationTwoId = $this->createOrganization(
            $userTwo,
            'Organisasi Kedua'
        );

        $categoryTwoId = $this->createReportCategory(
            $organizationTwoId
        );

        Sanctum::actingAs($userOne);

        $payload = $this->validReportPayload($categoryTwoId);

        $response = $this->postJson(
            "/api/organizations/{$organizationOne['organization_id']}/reports",
            $payload
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors('category_id');

        $this->assertDatabaseCount('reports', 0);

        $this->assertDatabaseMissing('organization_report_sequences', [
            'organization_id' => $organizationOne['organization_id'],
        ]);
    }

    /**
     * Kategori yang tidak tersedia ditolak.
     */
    public function test_invalid_category_is_rejected(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $payload = $this->validReportPayload(99999);

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            $payload
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors('category_id');

        $this->assertDatabaseCount('reports', 0);

        $this->assertDatabaseMissing('organization_report_sequences', [
            'organization_id' => $data['organization_id'],
        ]);
    }

    /**
     * Fasilitas dan lokasi yang tidak tersedia ditolak.
     */
    public function test_invalid_facility_and_location_are_rejected(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $payload = $this->validReportPayload($data['category_id']);

        $payload['facility_id'] = 99999;
        $payload['location_id'] = 99999;

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            $payload
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'facility_id',
                'location_id',
            ]);

        $this->assertDatabaseCount('reports', 0);

        $this->assertDatabaseMissing('organization_report_sequences', [
            'organization_id' => $data['organization_id'],
        ]);
    }

    /**
     * Priority di luar enum ditolak.
     */
    public function test_invalid_priority_is_rejected(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $payload = $this->validReportPayload($data['category_id']);

        $payload['priority'] = 'urgent';

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            $payload
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors('priority');

        $this->assertDatabaseCount('reports', 0);

        $this->assertDatabaseMissing('organization_report_sequences', [
            'organization_id' => $data['organization_id'],
        ]);
    }

    /**
     * Title dan description wajib diisi.
     */
    public function test_title_and_description_are_required(): void
    {
        $user = $this->createTestUser();

        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports",
            [
                'category_id' => $data['category_id'],
                'priority' => 'medium',
            ]
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'title',
                'description',
            ]);

        $this->assertDatabaseCount('reports', 0);

        $this->assertDatabaseMissing('organization_report_sequences', [
            'organization_id' => $data['organization_id'],
        ]);
    }
}
