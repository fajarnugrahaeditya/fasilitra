<?php

namespace Tests\Feature;

use App\Models\Organization;
use App\Models\User;
use App\Services\ReportNumberService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use RuntimeException;
use Tests\TestCase;

class ReportNumberServiceTest extends TestCase
{
    use RefreshDatabase;

    public function test_report_number_increments_sequentially(): void
    {
        $organization = $this->createOrganization();
        $service = app(ReportNumberService::class);

        $firstNumber = $service->withNextNumber(
            $organization,
            fn (string $number) => $number
        );

        $secondNumber = $service->withNextNumber(
            $organization,
            fn (string $number) => $number
        );

        $thirdNumber = $service->withNextNumber(
            $organization,
            fn (string $number) => $number
        );

        $this->assertSame('RPT-000001', $firstNumber);
        $this->assertSame('RPT-000002', $secondNumber);
        $this->assertSame('RPT-000003', $thirdNumber);
    }

    public function test_each_organization_has_its_own_sequence(): void
    {
        $organizationA = $this->createOrganization();
        $organizationB = $this->createOrganization();

        $service = app(ReportNumberService::class);

        $firstA = $service->withNextNumber(
            $organizationA,
            fn (string $number) => $number
        );

        $secondA = $service->withNextNumber(
            $organizationA,
            fn (string $number) => $number
        );

        $firstB = $service->withNextNumber(
            $organizationB,
            fn (string $number) => $number
        );

        $this->assertSame('RPT-000001', $firstA);
        $this->assertSame('RPT-000002', $secondA);
        $this->assertSame('RPT-000001', $firstB);
    }

    public function test_sequence_rolls_back_when_callback_fails(): void
    {
        $organization = $this->createOrganization();
        $service = app(ReportNumberService::class);

        try {
            $service->withNextNumber(
                $organization,
                function (string $number) {
                    throw new RuntimeException('Simulasi kegagalan.');
                }
            );
        } catch (RuntimeException $exception) {
            $this->assertSame(
                'Simulasi kegagalan.',
                $exception->getMessage()
            );
        }

        $nextNumber = $service->withNextNumber(
            $organization,
            fn (string $number) => $number
        );

        $this->assertSame('RPT-000001', $nextNumber);
    }

    private function createOrganization(): Organization
    {
        $user = User::factory()->create();

        $organization = new Organization();

        $organization->forceFill([
            'name' => 'Organisasi Test',
            'slug' => 'organisasi-test-' . uniqid(),
            'type' => 'company',
            'created_by' => $user->id,
            'is_active' => true,
        ]);

        $organization->save();

        return $organization;
    }
}
