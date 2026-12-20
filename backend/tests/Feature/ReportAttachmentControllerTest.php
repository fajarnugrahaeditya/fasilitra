<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportAttachmentControllerTest extends TestCase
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
        // Buat nomor laporan berdasarkan jumlah laporan
        // yang sudah ada dalam organisasi tersebut.
        $nextNumber = DB::table('reports')
            ->where('organization_id', $organizationId)
            ->count() + 1;

        $reportNumber = 'RPT-' . str_pad(
            (string) $nextNumber,
            6,
            '0',
            STR_PAD_LEFT
        );

        return DB::table('reports')->insertGetId([
            'organization_id' => $organizationId,
            'created_by_member_id' => $memberId,
            'report_number' => $reportNumber,
            'category_id' => $categoryId,
            'title' => 'AC tidak berfungsi',
            'description' => 'AC di ruang rapat tidak dingin.',
            'priority' => 'high',
            'status' => 'pending',
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    private function prepareOrganization(User $user): array
    {
        $organizationId = $this->createOrganization(
            $user,
            'Fasilitra Test'
        );

        $memberId = $this->createMembership(
            $organizationId,
            $user
        );

        $categoryId = $this->createReportCategory(
            $organizationId
        );

        $reportId = $this->createReport(
            $organizationId,
            $memberId,
            $categoryId
        );

        return [
            'organization_id' => $organizationId,
            'member_id' => $memberId,
            'category_id' => $categoryId,
            'report_id' => $reportId,
        ];
    }

    public function test_active_member_can_upload_report_attachment(): void
    {
        Storage::fake('local');

        $user = $this->createTestUser();
        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $file = UploadedFile::fake()->create(
            'kerusakan.pdf',
            100,
            'application/pdf'
        );

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports/{$data['report_id']}/attachments",
            [
                'attachment_type' => 'issue',
                'attachments' => [$file],
            ]
        );

        $response
            ->assertCreated()
            ->assertJsonPath(
                'message',
                'Lampiran laporan berhasil diunggah.'
            )
            ->assertJsonPath(
                'data.0.original_name',
                'kerusakan.pdf'
            )
            ->assertJsonPath(
                'data.0.attachment_type',
                'issue'
            );

        // Pastikan data lampiran tersimpan.
        $this->assertDatabaseHas('report_attachments', [
            'organization_id' => $data['organization_id'],
            'report_id' => $data['report_id'],
            'uploaded_by_member_id' => $data['member_id'],
            'original_name' => 'kerusakan.pdf',
            'attachment_type' => 'issue',
        ]);

        // Pastikan aktivitas upload tercatat.
        $this->assertDatabaseHas('report_activities', [
            'organization_id' => $data['organization_id'],
            'report_id' => $data['report_id'],
            'actor_member_id' => $data['member_id'],
            'activity_type' => 'attachment_uploaded',
            'note' => 'Lampiran laporan diunggah.',
        ]);

        // Pastikan detail lampiran tersimpan dalam new_value.
        $activity = DB::table('report_activities')
            ->where('organization_id', $data['organization_id'])
            ->where('report_id', $data['report_id'])
            ->where('activity_type', 'attachment_uploaded')
            ->first();

        $this->assertNotNull($activity);

        $newValue = json_decode($activity->new_value, true);

        $this->assertIsArray($newValue);

        $this->assertSame(
            'kerusakan.pdf',
            $newValue['original_name']
        );

        $this->assertSame(
            'issue',
            $newValue['attachment_type']
        );

        // Pastikan file benar-benar tersimpan.
        $path = DB::table('report_attachments')
            ->where('report_id', $data['report_id'])
            ->value('file_path');

        $this->assertNotNull($path);

        Storage::disk('local')->assertExists($path);
    }

    public function test_non_member_cannot_upload_report_attachment(): void
    {
        Storage::fake('local');

        $owner = $this->createTestUser();
        $outsider = $this->createTestUser();

        $data = $this->prepareOrganization($owner);

        Sanctum::actingAs($outsider);

        $file = UploadedFile::fake()->create(
            'kerusakan.pdf',
            100,
            'application/pdf'
        );

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports/{$data['report_id']}/attachments",
            [
                'attachment_type' => 'issue',
                'attachments' => [$file],
            ]
        );

        $response
            ->assertForbidden()
            ->assertJsonPath(
                'message',
                'Anda bukan anggota aktif organisasi ini.'
            );

        $this->assertDatabaseCount('report_attachments', 0);

        $this->assertDatabaseCount('report_activities', 0);

        $this->assertCount(
            0,
            Storage::disk('local')->allFiles()
        );
    }

    public function test_attachment_from_another_organization_cannot_be_uploaded_to_report(): void
    {
        Storage::fake('local');

        $user = $this->createTestUser();

        $firstOrganization = $this->prepareOrganization($user);

        $secondOrganizationId = $this->createOrganization(
            $user,
            'Fasilitra Test 2'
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

        $file = UploadedFile::fake()->create(
            'kerusakan.pdf',
            100,
            'application/pdf'
        );

        $response = $this->postJson(
            "/api/organizations/{$firstOrganization['organization_id']}/reports/{$secondReportId}/attachments",
            [
                'attachment_type' => 'issue',
                'attachments' => [$file],
            ]
        );

        $response->assertNotFound();

        $this->assertDatabaseCount('report_attachments', 0);

        $this->assertDatabaseCount('report_activities', 0);

        $this->assertCount(
            0,
            Storage::disk('local')->allFiles()
        );
    }

    public function test_invalid_attachment_type_is_rejected(): void
    {
        Storage::fake('local');

        $user = $this->createTestUser();
        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $file = UploadedFile::fake()->create(
            'kerusakan.pdf',
            100,
            'application/pdf'
        );

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports/{$data['report_id']}/attachments",
            [
                'attachment_type' => 'invalid',
                'attachments' => [$file],
            ]
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'attachment_type',
            ]);

        $this->assertDatabaseCount('report_attachments', 0);

        $this->assertDatabaseCount('report_activities', 0);

        $this->assertCount(
            0,
            Storage::disk('local')->allFiles()
        );
    }

    public function test_invalid_file_type_is_rejected(): void
    {
        Storage::fake('local');

        $user = $this->createTestUser();
        $data = $this->prepareOrganization($user);

        Sanctum::actingAs($user);

        $file = UploadedFile::fake()->create(
            'malware.exe',
            100,
            'application/x-msdownload'
        );

        $response = $this->postJson(
            "/api/organizations/{$data['organization_id']}/reports/{$data['report_id']}/attachments",
            [
                'attachment_type' => 'issue',
                'attachments' => [$file],
            ]
        );

        $response
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'attachments.0',
            ]);

        $this->assertDatabaseCount('report_attachments', 0);

        $this->assertDatabaseCount('report_activities', 0);

        $this->assertCount(
            0,
            Storage::disk('local')->allFiles()
        );
    }

    public function test_active_member_can_download_report_attachment(): void
    {
        Storage::fake('local');

        $user = $this->createTestUser();
        $data = $this->prepareOrganization($user);

        $path = "reports/{$data['report_id']}/attachments/kerusakan.pdf";

        Storage::disk('local')->put(
            $path,
            'Isi file PDF untuk pengujian.'
        );

        $attachmentId = DB::table('report_attachments')->insertGetId([
            'organization_id' => $data['organization_id'],
            'report_id' => $data['report_id'],
            'uploaded_by_member_id' => $data['member_id'],
            'attachment_type' => 'issue',
            'file_path' => $path,
            'original_name' => 'kerusakan.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 30,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        Sanctum::actingAs($user);

        $response = $this->get(
            "/api/organizations/{$data['organization_id']}/reports/{$data['report_id']}/attachments/{$attachmentId}"
        );

        $response
            ->assertOk()
            ->assertDownload('kerusakan.pdf');
    }

    public function test_attachment_from_another_report_cannot_be_downloaded(): void
    {
        Storage::fake('local');

        $user = $this->createTestUser();

        $firstReport = $this->prepareOrganization($user);

        // Laporan kedua menggunakan kategori yang sama,
        // tetapi memiliki nomor laporan yang berbeda.
        $secondReportId = $this->createReport(
            $firstReport['organization_id'],
            $firstReport['member_id'],
            $firstReport['category_id']
        );

        $path = "reports/{$firstReport['report_id']}/attachments/kerusakan.pdf";

        Storage::disk('local')->put(
            $path,
            'File pengujian.'
        );

        $attachmentId = DB::table('report_attachments')->insertGetId([
            'organization_id' => $firstReport['organization_id'],
            'report_id' => $firstReport['report_id'],
            'uploaded_by_member_id' => $firstReport['member_id'],
            'attachment_type' => 'issue',
            'file_path' => $path,
            'original_name' => 'kerusakan.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 16,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        Sanctum::actingAs($user);

        $response = $this->get(
            "/api/organizations/{$firstReport['organization_id']}/reports/{$secondReportId}/attachments/{$attachmentId}"
        );

        $response->assertNotFound();
    }
}
