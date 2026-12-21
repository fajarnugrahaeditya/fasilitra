<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Facility;
use App\Models\FacilityCategory;
use App\Models\Location;
use App\Models\OrganizationActivity;
use App\Models\OrganizationMember;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class FacilityController extends Controller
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
        int $facilityId,
        ?array $oldValue,
        ?array $newValue
    ): void {
        OrganizationActivity::create([
            'organization_id' => $organizationId,
            'actor_member_id' => $memberId,
            'activity_type' => $type,
            'target_type' => 'facility',
            'target_id' => $facilityId,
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

        $validated = $request->validate([
            'category_id' => ['sometimes', 'integer'],
            'location_id' => ['sometimes', 'integer'],
            'condition' => [
                'sometimes',
                Rule::in(['good', 'needs_repair', 'damaged']),
            ],
        ]);

        $query = Facility::query()
            ->where('organization_id', $organization)
            ->with([
                'category:id,name',
                'location:id,name',
            ])
            ->orderBy('name');

        if ($membership->role !== 'administrator') {
            $query->where('is_active', true);
        }

        if (isset($validated['category_id'])) {
            $query->where('facility_category_id', $validated['category_id']);
        }

        if (isset($validated['location_id'])) {
            $query->where('location_id', $validated['location_id']);
        }

        if (isset($validated['condition'])) {
            $query->where('condition', $validated['condition']);
        }

        return response()->json([
            'message' => 'Daftar fasilitas berhasil diambil.',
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
                'message' => 'Hanya administrator yang dapat mengelola fasilitas.',
            ], 403);
        }

        $validated = $request->validate([
            'facility_category_id' => [
                'required',
                'integer',
                Rule::exists('facility_categories', 'id')
                    ->where('organization_id', $organization)
                    ->where('is_active', true),
            ],
            'location_id' => [
                'nullable',
                'integer',
                Rule::exists('locations', 'id')
                    ->where('organization_id', $organization)
                    ->where('is_active', true),
            ],
            'code' => [
                'required',
                'string',
                'max:50',
                Rule::unique('facilities', 'code')
                    ->where('organization_id', $organization),
            ],
            'name' => ['required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'condition' => [
                'sometimes',
                Rule::in(['good', 'needs_repair', 'damaged']),
            ],
        ]);

        $facility = DB::transaction(function () use (
            $validated,
            $organization,
            $membership
        ) {
            $facility = new Facility();

            $facility->forceFill([
                'organization_id' => $organization,
                'facility_category_id' => $validated['facility_category_id'],
                'location_id' => $validated['location_id'] ?? null,
                'code' => $validated['code'],
                'name' => $validated['name'],
                'description' => $validated['description'] ?? null,
                'condition' => $validated['condition'] ?? 'good',
                'is_active' => true,
            ]);

            $facility->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'facility_created',
                $facility->id,
                null,
                $facility->only([
                    'facility_category_id',
                    'location_id',
                    'code',
                    'name',
                    'description',
                    'condition',
                    'is_active',
                ])
            );

            return $facility->load([
                'category:id,name',
                'location:id,name',
            ]);
        });

        return response()->json([
            'message' => 'Fasilitas berhasil dibuat.',
            'data' => $facility,
        ], 201);
    }

    public function update(
        Request $request,
        int $organization,
        int $facility
    ) {
        $membership = $this->getMembership(
            $request,
            $organization,
            true
        );

        if (! $membership) {
            return response()->json([
                'message' => 'Hanya administrator yang dapat mengelola fasilitas.',
            ], 403);
        }

        $facilityModel = Facility::query()
            ->where('organization_id', $organization)
            ->findOrFail($facility);

        $validated = $request->validate([
            'facility_category_id' => [
                'sometimes',
                'required',
                'integer',
                Rule::exists('facility_categories', 'id')
                    ->where('organization_id', $organization)
                    ->where('is_active', true),
            ],
            'location_id' => [
                'sometimes',
                'nullable',
                'integer',
                Rule::exists('locations', 'id')
                    ->where('organization_id', $organization)
                    ->where('is_active', true),
            ],
            'code' => [
                'sometimes',
                'required',
                'string',
                'max:50',
                Rule::unique('facilities', 'code')
                    ->where('organization_id', $organization)
                    ->ignore($facilityModel->id),
            ],
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'description' => ['sometimes', 'nullable', 'string'],
            'condition' => [
                'sometimes',
                Rule::in(['good', 'needs_repair', 'damaged']),
            ],
        ]);

        if (empty($validated)) {
            return response()->json([
                'message' => 'Tidak ada data yang diperbarui.',
            ], 422);
        }

        $updated = DB::transaction(function () use (
            $facilityModel,
            $validated,
            $organization,
            $membership
        ) {
            $oldValue = $facilityModel->only([
                'facility_category_id',
                'location_id',
                'code',
                'name',
                'description',
                'condition',
                'is_active',
            ]);

            $facilityModel->forceFill($validated);
            $facilityModel->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'facility_updated',
                $facilityModel->id,
                $oldValue,
                $facilityModel->only([
                    'facility_category_id',
                    'location_id',
                    'code',
                    'name',
                    'description',
                    'condition',
                    'is_active',
                ])
            );

            return $facilityModel->fresh()->load([
                'category:id,name',
                'location:id,name',
            ]);
        });

        return response()->json([
            'message' => 'Fasilitas berhasil diperbarui.',
            'data' => $updated,
        ]);
    }

    public function updateStatus(
        Request $request,
        int $organization,
        int $facility
    ) {
        $membership = $this->getMembership(
            $request,
            $organization,
            true
        );

        if (! $membership) {
            return response()->json([
                'message' => 'Hanya administrator yang dapat mengelola fasilitas.',
            ], 403);
        }

        $validated = $request->validate([
            'status' => ['required', Rule::in(['active', 'inactive'])],
        ]);

        $facilityModel = Facility::query()
            ->where('organization_id', $organization)
            ->findOrFail($facility);

        $newStatus = $validated['status'] === 'active';

        if ($facilityModel->is_active === $newStatus) {
            return response()->json([
                'message' => 'Status fasilitas sudah sesuai.',
            ], 422);
        }

        if ($newStatus) {
            $categoryIsActive = FacilityCategory::query()
                ->where('organization_id', $organization)
                ->whereKey($facilityModel->facility_category_id)
                ->where('is_active', true)
                ->exists();

            if (! $categoryIsActive) {
                return response()->json([
                    'message' => 'Fasilitas tidak dapat diaktifkan karena kategorinya tidak aktif.',
                ], 422);
            }

            if ($facilityModel->location_id !== null) {
                $locationIsActive = Location::query()
                    ->where('organization_id', $organization)
                    ->whereKey($facilityModel->location_id)
                    ->where('is_active', true)
                    ->exists();

                if (! $locationIsActive) {
                    return response()->json([
                        'message' => 'Fasilitas tidak dapat diaktifkan karena lokasinya tidak aktif.',
                    ], 422);
                }
            }
        }

        DB::transaction(function () use (
            $facilityModel,
            $newStatus,
            $organization,
            $membership
        ) {
            $oldValue = ['is_active' => $facilityModel->is_active];

            $facilityModel->is_active = $newStatus;
            $facilityModel->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'facility_status_updated',
                $facilityModel->id,
                $oldValue,
                ['is_active' => $newStatus]
            );
        });

        return response()->json([
            'message' => 'Status fasilitas berhasil diperbarui.',
            'data' => $facilityModel->fresh()->load([
                'category:id,name',
                'location:id,name',
            ]),
        ]);
    }
}