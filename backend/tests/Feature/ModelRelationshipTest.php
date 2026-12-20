<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\Facility;
use App\Models\FacilityCategory;
use App\Models\Location;
use App\Models\Organization;
use App\Models\OrganizationActivity;
use App\Models\OrganizationMember;
use App\Models\Report;
use App\Models\ReportActivity;
use App\Models\ReportAttachment;
use App\Models\ReportCategory;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ModelRelationshipTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_have_multiple_organization_memberships(): void
    {
        $user = User::factory()->create();

        $organization1 = $this->createOrganization();
        $organization2 = $this->createOrganization();

        $this->createMember($organization1, $user);
        $this->createMember($organization2, $user);

        $this->assertCount(2, $user->organizationMemberships);
    }

    public function test_organization_can_have_multiple_members_and_an_owner(): void
    {
        $organization = $this->createOrganization();

        $owner = $this->createMember(
            $organization,
            User::factory()->create(),
            'administrator',
            true
        );

        $this->createMember(
            $organization,
            User::factory()->create(),
            'technician'
        );

        $this->assertCount(2, $organization->members);
        $this->assertSame($owner->id, $organization->ownerMember->id);
    }

    public function test_location_supports_parent_and_children_relationships(): void
    {
        $organization = $this->createOrganization();

        $building = $this->createFixture(Location::class, [
            'organization_id' => $organization->id,
            'name' => 'Gedung A',
            'is_active' => true,
        ]);

        $floor = $this->createFixture(Location::class, [
            'organization_id' => $organization->id,
            'parent_id' => $building->id,
            'name' => 'Lantai 1',
            'is_active' => true,
        ]);

        $this->assertSame($building->id, $floor->parent->id);
        $this->assertSame($floor->id, $building->children->first()->id);
    }

    public function test_facility_belongs_to_category_and_location(): void
    {
        $organization = $this->createOrganization();

        $category = $this->createFixture(FacilityCategory::class, [
            'organization_id' => $organization->id,
            'name' => 'Elektronik',
            'is_active' => true,
        ]);

        $location = $this->createFixture(Location::class, [
            'organization_id' => $organization->id,
            'name' => 'Ruang Server',
            'is_active' => true,
        ]);

        $facility = $this->createFixture(Facility::class, [
            'organization_id' => $organization->id,
            'facility_category_id' => $category->id,
            'location_id' => $location->id,
            'code' => 'FAS-001',
            'name' => 'AC Server',
            'condition' => 'good',
            'is_active' => true,
        ]);

        $this->assertSame($category->id, $facility->category->id);
        $this->assertSame($location->id, $facility->location->id);
        $this->assertCount(1, $category->facilities);
        $this->assertCount(1, $location->facilities);
    }

    public function test_report_has_correct_relationships(): void
    {
        $organization = $this->createOrganization();

        $creator = $this->createMember(
            $organization,
            User::factory()->create()
        );

        $technician = $this->createMember(
            $organization,
            User::factory()->create(),
            'technician'
        );

        $category = $this->createFixture(ReportCategory::class, [
            'organization_id' => $organization->id,
            'name' => 'Kerusakan Fasilitas',
            'is_active' => true,
        ]);

        $facilityCategory = $this->createFixture(FacilityCategory::class, [
            'organization_id' => $organization->id,
            'name' => 'Elektronik',
            'is_active' => true,
        ]);

        $location = $this->createFixture(Location::class, [
            'organization_id' => $organization->id,
            'name' => 'Ruang Rapat',
            'is_active' => true,
        ]);

        $facility = $this->createFixture(Facility::class, [
            'organization_id' => $organization->id,
            'facility_category_id' => $facilityCategory->id,
            'location_id' => $location->id,
            'code' => 'FAS-002',
            'name' => 'Proyektor',
            'condition' => 'needs_repair',
            'is_active' => true,
        ]);

        $report = $this->createFixture(Report::class, [
            'organization_id' => $organization->id,
            'created_by_member_id' => $creator->id,
            'assigned_to_member_id' => $technician->id,
            'facility_id' => $facility->id,
            'category_id' => $category->id,
            'location_id' => $location->id,
            'report_number' => 'RPT-0001',
            'title' => 'Proyektor tidak menyala',
            'description' => 'Proyektor tidak dapat digunakan.',
            'priority' => 'medium',
            'status' => 'pending',
            'reopen_count' => 0,
        ]);

        $this->assertSame($creator->id, $report->creator->id);
        $this->assertSame($technician->id, $report->assignedTo->id);
        $this->assertSame($category->id, $report->category->id);
        $this->assertSame($facility->id, $report->facility->id);
        $this->assertSame($location->id, $report->location->id);

        $this->assertCount(1, $creator->createdReports);
        $this->assertCount(1, $technician->assignedReports);
    }

    public function test_report_can_have_attachments_and_activities(): void
    {
        $organization = $this->createOrganization();

        $member = $this->createMember(
            $organization,
            User::factory()->create()
        );

        $category = $this->createFixture(ReportCategory::class, [
            'organization_id' => $organization->id,
            'name' => 'Kelistrikan',
            'is_active' => true,
        ]);

        $report = $this->createFixture(Report::class, [
            'organization_id' => $organization->id,
            'created_by_member_id' => $member->id,
            'category_id' => $category->id,
            'report_number' => 'RPT-0002',
            'title' => 'Lampu mati',
            'description' => 'Lampu ruangan tidak menyala.',
            'priority' => 'low',
            'status' => 'pending',
            'reopen_count' => 0,
        ]);

        $attachment = $this->createFixture(ReportAttachment::class, [
            'organization_id' => $organization->id,
            'report_id' => $report->id,
            'uploaded_by_member_id' => $member->id,
            'attachment_type' => 'issue',
            'file_path' => 'reports/example.jpg',
            'original_name' => 'lampu.jpg',
            'mime_type' => 'image/jpeg',
            'file_size' => 1024,
        ]);

        $activity = $this->createFixture(ReportActivity::class, [
            'organization_id' => $organization->id,
            'report_id' => $report->id,
            'actor_member_id' => $member->id,
            'activity_type' => 'report_created',
            'note' => 'Laporan dibuat.',
        ]);

        $this->assertSame($report->id, $attachment->report->id);
        $this->assertSame($report->id, $activity->report->id);
        $this->assertSame($member->id, $attachment->uploader->id);
        $this->assertSame($member->id, $activity->actor->id);

        $this->assertCount(1, $report->attachments);
        $this->assertCount(1, $report->activities);
    }

    public function test_organization_can_have_activities(): void
    {
        $organization = $this->createOrganization();

        $member = $this->createMember(
            $organization,
            User::factory()->create()
        );

        $activity = $this->createFixture(OrganizationActivity::class, [
            'organization_id' => $organization->id,
            'actor_member_id' => $member->id,
            'activity_type' => 'member_joined',
            'target_type' => 'organization_member',
            'target_id' => $member->id,
            'new_value' => ['status' => 'active'],
            'note' => 'Anggota bergabung.',
        ]);

        $this->assertCount(1, $organization->activities);
        $this->assertSame($member->id, $activity->actor->id);

        $this->assertSame(
            'active',
            $activity->new_value['status']
        );
    }

    public function test_announcement_belongs_to_organization_and_creator(): void
    {
        $organization = $this->createOrganization();

        $creator = $this->createMember(
            $organization,
            User::factory()->create(),
            'administrator'
        );

        $announcement = $this->createFixture(Announcement::class, [
            'organization_id' => $organization->id,
            'created_by_member_id' => $creator->id,
            'title' => 'Pemeliharaan Fasilitas',
            'content' => 'Akan dilakukan pemeliharaan fasilitas.',
            'status' => Announcement::STATUS_PUBLISHED,
            'published_at' => now(),
        ]);

        $this->assertSame(
            $organization->id,
            $announcement->organization->id
        );

        $this->assertSame(
            $creator->id,
            $announcement->creator->id
        );

        $this->assertSame(
            Announcement::STATUS_PUBLISHED,
            $announcement->status
        );

        $this->assertNotNull($announcement->published_at);
    }

    private function createOrganization(): Organization
    {
        return $this->createFixture(Organization::class, [
            'created_by' => User::factory()->create()->id,
            'name' => 'Organisasi Fasilitra',
            'slug' => fake()->unique()->slug(),
            'type' => 'company',
            'is_active' => true,
        ]);
    }

    private function createMember(
        Organization $organization,
        User $user,
        string $role = 'administrator',
        bool $isOwner = false
    ): OrganizationMember {
        return $this->createFixture(OrganizationMember::class, [
            'organization_id' => $organization->id,
            'user_id' => $user->id,
            'role' => $role,
            'status' => 'active',
            'joined_at' => now(),
            'is_owner' => $isOwner,
        ]);
    }

    /**
     * Create trusted model fixtures without changing production fillable rules.
     *
     * @template T of Model
     *
     * @param class-string<T> $modelClass
     * @param array<string, mixed> $attributes
     * @return T
     */
    private function createFixture(
        string $modelClass,
        array $attributes
    ): Model {
        $model = new $modelClass();

        $model->forceFill($attributes);
        $model->save();

        return $model;
    }
}
