<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Facility;
use App\Models\FacilityCategory;
use App\Models\OrganizationActivity;
use App\Models\OrganizationMember;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class FacilityCategoryController extends Controller
{
    private function getMembership(
        Request $request,
        int $organizationId,
        bool $administratorOnly = false
    ): ?OrganizationMember {
        return OrganizationMember::query()
            ->where('organization_id', $organizationId)
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->whereHas('organization', fn ($query) => $query->where('is_active', true))
            ->when(
                $administratorOnly,
                fn ($query) => $query->where('role', 'administrator')
            )
            ->first();
    }

    private function recordActivity(
        int $organizationId,
        int $memberId,
        string $type,
        int $categoryId,
        ?array $oldValue,
        ?array $newValue
    ): void {
        OrganizationActivity::create([
            'organization_id' => $organizationId,
            'actor_member_id' => $memberId,
            'activity_type' => $type,
            'target_type' => 'facility_category',
            'target_id' => $categoryId,
            'old_value' => $oldValue,
            'new_value' => $newValue,
        ]);
    }

    public function index(Request $request, int $organization)
    {
        $membership = $this->getMembership($request, $organization);

        if (! $membership) {
            return response()->json([
                'message' => 'Anda tidak memiliki akses ke organisasi ini.',
            ], 403);
        }

        $query = FacilityCategory::query()
            ->where('organization_id', $organization)
            ->orderBy('name');

        if ($membership->role !== 'administrator') {
            $query->where('is_active', true);
        }

        return response()->json([
            'message' => 'Daftar kategori fasilitas berhasil diambil.',
            'data' => $query->get(),
        ]);
    }

    public function store(Request $request, int $organization)
    {
        $membership = $this->getMembership(
            $request,
            $organization,
            true
        );

        if (! $membership) {
            return response()->json([
                'message' => 'Hanya administrator yang dapat mengelola kategori fasilitas.',
            ], 403);
        }

        $validated = $request->validate([
            'name' => [
                'required',
                'string',
                'max:255',
                Rule::unique('facility_categories', 'name')
                    ->where('organization_id', $organization),
            ],
            'description' => ['nullable', 'string'],
        ]);

        $category = DB::transaction(function () use (
            $validated,
            $organization,
            $membership
        ) {
            $category = new FacilityCategory();

            $category->forceFill([
                'organization_id' => $organization,
                'name' => $validated['name'],
                'description' => $validated['description'] ?? null,
                'is_active' => true,
            ]);

            $category->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'facility_category_created',
                $category->id,
                null,
                $category->only(['name', 'description', 'is_active'])
            );

            return $category;
        });

        return response()->json([
            'message' => 'Kategori fasilitas berhasil dibuat.',
            'data' => $category,
        ], 201);
    }

    public function update(
        Request $request,
        int $organization,
        int $category
    ) {
        $membership = $this->getMembership(
            $request,
            $organization,
            true
        );

        if (! $membership) {
            return response()->json([
                'message' => 'Hanya administrator yang dapat mengelola kategori fasilitas.',
            ], 403);
        }

        $categoryModel = FacilityCategory::query()
            ->where('organization_id', $organization)
            ->findOrFail($category);

        $validated = $request->validate([
            'name' => [
                'sometimes',
                'required',
                'string',
                'max:255',
                Rule::unique('facility_categories', 'name')
                    ->where('organization_id', $organization)
                    ->ignore($categoryModel->id),
            ],
            'description' => ['sometimes', 'nullable', 'string'],
        ]);

        if (empty($validated)) {
            return response()->json([
                'message' => 'Tidak ada data yang diperbarui.',
            ], 422);
        }

        $updated = DB::transaction(function () use (
            $categoryModel,
            $validated,
            $organization,
            $membership
        ) {
            $oldValue = $categoryModel->only([
                'name',
                'description',
                'is_active',
            ]);

            $categoryModel->fill($validated);
            $categoryModel->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'facility_category_updated',
                $categoryModel->id,
                $oldValue,
                $categoryModel->only([
                    'name',
                    'description',
                    'is_active',
                ])
            );

            return $categoryModel->fresh();
        });

        return response()->json([
            'message' => 'Kategori fasilitas berhasil diperbarui.',
            'data' => $updated,
        ]);
    }

    public function updateStatus(
        Request $request,
        int $organization,
        int $category
    ) {
        $membership = $this->getMembership(
            $request,
            $organization,
            true
        );

        if (! $membership) {
            return response()->json([
                'message' => 'Hanya administrator yang dapat mengelola kategori fasilitas.',
            ], 403);
        }

        $validated = $request->validate([
            'status' => ['required', Rule::in(['active', 'inactive'])],
        ]);

        $categoryModel = FacilityCategory::query()
            ->where('organization_id', $organization)
            ->findOrFail($category);

        $newStatus = $validated['status'] === 'active';

        if ($categoryModel->is_active === $newStatus) {
            return response()->json([
                'message' => 'Status kategori sudah sesuai.',
            ], 422);
        }

        if (! $newStatus) {
            $hasActiveFacilities = Facility::query()
                ->where('organization_id', $organization)
                ->where('facility_category_id', $categoryModel->id)
                ->where('is_active', true)
                ->exists();

            if ($hasActiveFacilities) {
                return response()->json([
                    'message' => 'Kategori tidak dapat dinonaktifkan karena masih memiliki fasilitas aktif.',
                ], 422);
            }
        }

        DB::transaction(function () use (
            $categoryModel,
            $newStatus,
            $organization,
            $membership
        ) {
            $oldValue = ['is_active' => $categoryModel->is_active];

            $categoryModel->is_active = $newStatus;
            $categoryModel->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'facility_category_status_updated',
                $categoryModel->id,
                $oldValue,
                ['is_active' => $newStatus]
            );
        });

        return response()->json([
            'message' => 'Status kategori fasilitas berhasil diperbarui.',
            'data' => $categoryModel->fresh(),
        ]);
    }
}