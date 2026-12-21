<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Facility;
use App\Models\Location;
use App\Models\Organization;
use App\Models\OrganizationActivity;
use App\Models\OrganizationMember;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class LocationController extends Controller
{
    /**
     * Memastikan pengguna adalah anggota aktif organisasi.
     */
    private function getActiveMembership(
        Request $request,
        int $organizationId
    ): ?OrganizationMember {
        return OrganizationMember::query()
            ->where('organization_id', $organizationId)
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->whereHas('organization', function ($query) {
                $query->where('is_active', true);
            })
            ->first();
    }

    /**
     * Memastikan pengguna memiliki hak pengelolaan.
     */
    private function getAdministratorMembership(
        Request $request,
        int $organizationId
    ): ?OrganizationMember {
        return OrganizationMember::query()
            ->where('organization_id', $organizationId)
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->where('role', 'administrator')
            ->whereHas('organization', function ($query) {
                $query->where('is_active', true);
            })
            ->first();
    }

    /**
     * Memeriksa apakah nama lokasi sudah digunakan
     * pada level parent yang sama.
     */
    private function hasDuplicateName(
        int $organizationId,
        string $name,
        ?int $parentId,
        ?int $exceptId = null
    ): bool {
        $query = Location::query()
            ->where('organization_id', $organizationId)
            ->where('name', $name);

        if ($parentId === null) {
            $query->whereNull('parent_id');
        } else {
            $query->where('parent_id', $parentId);
        }

        if ($exceptId !== null) {
            $query->where('id', '!=', $exceptId);
        }

        return $query->exists();
    }

    /**
     * Memastikan parent baru tidak menyebabkan siklus hierarki.
     */
    private function wouldCreateCycle(
        int $organizationId,
        int $locationId,
        ?int $parentId
    ): bool {
        $visited = [];

        while ($parentId !== null) {
            if ($parentId === $locationId) {
                return true;
            }

            if (in_array($parentId, $visited, true)) {
                return true;
            }

            $visited[] = $parentId;

            $parentId = Location::query()
                ->where('organization_id', $organizationId)
                ->whereKey($parentId)
                ->value('parent_id');
        }

        return false;
    }

    /**
     * Mencatat aktivitas lokasi.
     */
    private function recordActivity(
        int $organizationId,
        int $memberId,
        string $activityType,
        Location $location,
        ?array $oldValue,
        ?array $newValue,
        string $note
    ): void {
        OrganizationActivity::create([
            'organization_id' => $organizationId,
            'actor_member_id' => $memberId,
            'activity_type' => $activityType,
            'target_type' => 'location',
            'target_id' => $location->id,
            'old_value' => $oldValue,
            'new_value' => $newValue,
            'note' => $note,
        ]);
    }

    /**
     * Menampilkan daftar lokasi organisasi.
     *
     * Administrator dapat melihat lokasi aktif dan nonaktif.
     * Anggota lainnya hanya melihat lokasi aktif.
     */
    public function index(
        Request $request,
        int $organization
    ): JsonResponse {
        $membership = $this->getActiveMembership(
            $request,
            $organization
        );

        if ($membership === null) {
            return response()->json([
                'message' => 'Anda bukan anggota aktif organisasi ini.',
            ], 403);
        }

        $query = Location::query()
            ->where('organization_id', $organization)
            ->with('parent:id,name');

        if ($membership->role !== 'administrator') {
            $query->where('is_active', true);
        }

        $locations = $query
            ->orderBy('parent_id')
            ->orderBy('name')
            ->get();

        return response()->json([
            'message' => 'Daftar lokasi berhasil diambil.',
            'data' => $locations,
        ]);
    }

    /**
     * Membuat lokasi baru.
     */
    public function store(
        Request $request,
        int $organization
    ): JsonResponse {
        $membership = $this->getAdministratorMembership(
            $request,
            $organization
        );

        if ($membership === null) {
            return response()->json([
                'message' => 'Akses ditolak. Administrator diperlukan.',
            ], 403);
        }

        $validated = $request->validate([
            'name' => [
                'required',
                'string',
                'max:255',
            ],
            'description' => [
                'nullable',
                'string',
            ],
            'parent_id' => [
                'sometimes',
                'nullable',
                'integer',
                Rule::exists('locations', 'id')
                    ->where('organization_id', $organization)
                    ->where('is_active', true),
            ],
        ]);

        $parentId = $validated['parent_id'] ?? null;

        if ($this->hasDuplicateName(
            $organization,
            $validated['name'],
            $parentId
        )) {
            return response()->json([
                'message' => 'Nama lokasi sudah digunakan pada level ini.',
                'errors' => [
                    'name' => [
                        'Nama lokasi harus berbeda dalam level parent yang sama.',
                    ],
                ],
            ], 422);
        }

        $location = DB::transaction(function () use (
            $organization,
            $membership,
            $validated,
            $parentId
        ) {
            $location = new Location();

            $location->forceFill([
                'organization_id' => $organization,
                'parent_id' => $parentId,
                'name' => $validated['name'],
                'description' => $validated['description'] ?? null,
                'is_active' => true,
            ]);

            $location->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'location_created',
                $location,
                null,
                [
                    'name' => $location->name,
                    'parent_id' => $location->parent_id,
                    'description' => $location->description,
                ],
                'Lokasi organisasi dibuat.'
            );

            return $location;
        });

        return response()->json([
            'message' => 'Lokasi berhasil dibuat.',
            'data' => $location->load('parent:id,name'),
        ], 201);
    }

    /**
     * Memperbarui informasi lokasi.
     */
    public function update(
        Request $request,
        int $organization,
        int $location
    ): JsonResponse {
        $membership = $this->getAdministratorMembership(
            $request,
            $organization
        );

        if ($membership === null) {
            return response()->json([
                'message' => 'Akses ditolak. Administrator diperlukan.',
            ], 403);
        }

        $locationModel = Location::query()
            ->where('organization_id', $organization)
            ->whereKey($location)
            ->firstOrFail();

        $validated = $request->validate([
            'name' => [
                'sometimes',
                'required',
                'string',
                'max:255',
            ],
            'description' => [
                'sometimes',
                'nullable',
                'string',
            ],
            'parent_id' => [
                'sometimes',
                'nullable',
                'integer',
                Rule::exists('locations', 'id')
                    ->where('organization_id', $organization)
                    ->where('is_active', true),
            ],
        ]);

        if (empty($validated)) {
            return response()->json([
                'message' => 'Tidak ada data yang diperbarui.',
            ], 422);
        }

        $newName = $validated['name'] ?? $locationModel->name;

        $newParentId = array_key_exists('parent_id', $validated)
            ? $validated['parent_id']
            : $locationModel->parent_id;

        if ($newParentId !== null && (int) $newParentId === (int) $location) {
            return response()->json([
                'message' => 'Lokasi tidak dapat menjadi parent dirinya sendiri.',
                'errors' => [
                    'parent_id' => [
                        'Parent lokasi tidak valid.',
                    ],
                ],
            ], 422);
        }

        if ($newParentId !== null && $this->wouldCreateCycle(
            $organization,
            $locationModel->id,
            (int) $newParentId
        )) {
            return response()->json([
                'message' => 'Perubahan parent akan menyebabkan siklus hierarki.',
                'errors' => [
                    'parent_id' => [
                        'Parent tidak boleh merupakan turunan lokasi ini.',
                    ],
                ],
            ], 422);
        }

        if ($this->hasDuplicateName(
            $organization,
            $newName,
            $newParentId,
            $locationModel->id
        )) {
            return response()->json([
                'message' => 'Nama lokasi sudah digunakan pada level ini.',
                'errors' => [
                    'name' => [
                        'Nama lokasi harus berbeda dalam level parent yang sama.',
                    ],
                ],
            ], 422);
        }

        $oldValue = [
            'name' => $locationModel->name,
            'parent_id' => $locationModel->parent_id,
            'description' => $locationModel->description,
        ];

        DB::transaction(function () use (
            $locationModel,
            $validated,
            $newParentId,
            $newName,
            $oldValue,
            $organization,
            $membership
        ) {
            $locationModel->forceFill([
                'name' => $newName,
                'parent_id' => $newParentId,
                'description' => array_key_exists(
                    'description',
                    $validated
                )
                    ? $validated['description']
                    : $locationModel->description,
            ]);

            $locationModel->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'location_updated',
                $locationModel,
                $oldValue,
                [
                    'name' => $locationModel->name,
                    'parent_id' => $locationModel->parent_id,
                    'description' => $locationModel->description,
                ],
                'Informasi lokasi diperbarui.'
            );
        });

        return response()->json([
            'message' => 'Lokasi berhasil diperbarui.',
            'data' => $locationModel->fresh()->load('parent:id,name'),
        ]);
    }

    /**
     * Mengaktifkan atau menonaktifkan lokasi.
     */
    public function updateStatus(
        Request $request,
        int $organization,
        int $location
    ): JsonResponse {
        $membership = $this->getAdministratorMembership(
            $request,
            $organization
        );

        if ($membership === null) {
            return response()->json([
                'message' => 'Akses ditolak. Administrator diperlukan.',
            ], 403);
        }

        $validated = $request->validate([
            'status' => [
                'required',
                Rule::in(['active', 'inactive']),
            ],
        ]);

        $locationModel = Location::query()
            ->where('organization_id', $organization)
            ->whereKey($location)
            ->firstOrFail();

        $newStatus = $validated['status'];
        $isActive = $newStatus === 'active';

        if ($locationModel->is_active === $isActive) {
            return response()->json([
                'message' => 'Status lokasi tidak berubah.',
                'data' => $locationModel,
            ]);
        }

        if ($isActive && $locationModel->parent_id !== null) {
            $parentActive = Location::query()
                ->where('organization_id', $organization)
                ->whereKey($locationModel->parent_id)
                ->where('is_active', true)
                ->exists();

            if (! $parentActive) {
                return response()->json([
                    'message' => 'Aktifkan parent lokasi terlebih dahulu.',
                ], 422);
            }
        }

        if (! $isActive) {
            $hasActiveChildren = Location::query()
                ->where('organization_id', $organization)
                ->where('parent_id', $locationModel->id)
                ->where('is_active', true)
                ->exists();

            $hasActiveFacilities = Facility::query()
                ->where('organization_id', $organization)
                ->where('location_id', $locationModel->id)
                ->where('is_active', true)
                ->exists();

            if ($hasActiveChildren || $hasActiveFacilities) {
                return response()->json([
                    'message' => 'Lokasi masih memiliki lokasi turunan atau fasilitas aktif.',
                ], 422);
            }
        }

        DB::transaction(function () use (
            $locationModel,
            $isActive,
            $organization,
            $membership,
            $newStatus
        ) {
            $oldStatus = $locationModel->is_active
                ? 'active'
                : 'inactive';

            $locationModel->forceFill([
                'is_active' => $isActive,
            ])->save();

            $this->recordActivity(
                $organization,
                $membership->id,
                'location_status_updated',
                $locationModel,
                ['status' => $oldStatus],
                ['status' => $newStatus],
                'Status lokasi diperbarui.'
            );
        });

        return response()->json([
            'message' => 'Status lokasi berhasil diperbarui.',
            'data' => $locationModel->fresh(),
        ]);
    }
}
