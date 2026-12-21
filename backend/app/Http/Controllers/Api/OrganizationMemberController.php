<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\OrganizationActivity;
use App\Models\OrganizationMember;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class OrganizationMemberController extends Controller
{
    /**
     * Mengambil membership administrator aktif.
     */
    private function getAdministratorMembership(
        Request $request,
        int $organizationId
    ): ?OrganizationMember {
        return OrganizationMember::query()
            ->where('organization_id', $organizationId)
            ->where('user_id', $request->user()->id)
            ->where('role', 'administrator')
            ->where('status', 'active')
            ->whereHas('organization', function ($query) {
                $query->where('is_active', true);
            })
            ->first();
    }

    /**
     * Mengambil membership aktif pengguna dalam organisasi.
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
     * Format data anggota untuk response API.
     */
    private function formatMember(OrganizationMember $member): array
    {
        return [
            'id' => $member->id,
            'user_id' => $member->user_id,
            'name' => $member->user->name,
            'email' => $member->user->email,
            'role' => $member->role,
            'is_owner' => $member->is_owner,
            'status' => $member->status,
            'joined_at' => $member->joined_at,
        ];
    }

    /**
     * Menampilkan daftar anggota organisasi.
     *
     * Administrator dapat melihat anggota aktif dan nonaktif.
     * Anggota biasa hanya dapat melihat anggota aktif.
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

        $query = OrganizationMember::query()
            ->where('organization_id', $organization)
            ->with('user')
            ->orderBy('is_owner', 'desc')
            ->orderBy('joined_at');

        if ($membership->role !== 'administrator') {
            $query->where('status', 'active');
        }

        $members = $query->get()->map(
            fn (OrganizationMember $member) => $this->formatMember($member)
        );

        return response()->json([
            'message' => 'Daftar anggota berhasil diambil.',
            'data' => $members,
        ]);
    }

    /**
     * Mengubah peran anggota.
     *
     * Peran administrator tidak dapat diberikan melalui endpoint ini.
     */
    public function update(
        Request $request,
        int $organization,
        int $member
    ): JsonResponse {
        $actor = $this->getAdministratorMembership(
            $request,
            $organization
        );

        if ($actor === null) {
            return response()->json([
                'message' => 'Akses ditolak. Administrator diperlukan.',
            ], 403);
        }

        $validated = $request->validate([
            'role' => [
                'required',
                Rule::in(['technician', 'staff']),
            ],
        ]);

        $result = DB::transaction(function () use (
            $organization,
            $member,
            $actor,
            $validated
        ) {
            $target = OrganizationMember::query()
                ->where('organization_id', $organization)
                ->whereKey($member)
                ->lockForUpdate()
                ->first();

            if ($target === null) {
                return [
                    'error' => 'Anggota tidak ditemukan.',
                    'status' => 404,
                ];
            }

            if ($target->is_owner) {
                return [
                    'error' => 'Peran pemilik organisasi tidak dapat diubah.',
                    'status' => 422,
                ];
            }

            if ($target->role === $validated['role']) {
                return [
                    'error' => 'Anggota sudah memiliki peran tersebut.',
                    'status' => 422,
                ];
            }

            if (
                $target->status === 'active' &&
                $target->role === 'administrator'
            ) {
                $activeAdministrators = OrganizationMember::query()
                    ->where('organization_id', $organization)
                    ->where('role', 'administrator')
                    ->where('status', 'active')
                    ->count();

                if ($activeAdministrators <= 1) {
                    return [
                        'error' => 'Administrator aktif terakhir tidak dapat diturunkan perannya.',
                        'status' => 422,
                    ];
                }
            }

            $oldRole = $target->role;

            $target->update([
                'role' => $validated['role'],
            ]);

            OrganizationActivity::create([
                'organization_id' => $organization,
                'actor_member_id' => $actor->id,
                'activity_type' => 'member_role_updated',
                'target_type' => 'organization_member',
                'target_id' => $target->id,
                'old_value' => [
                    'role' => $oldRole,
                ],
                'new_value' => [
                    'role' => $target->role,
                ],
                'note' => 'Peran anggota organisasi diperbarui.',
            ]);

            return [
                'member' => $target->load('user'),
            ];
        });

        if (isset($result['error'])) {
            return response()->json([
                'message' => $result['error'],
            ], $result['status']);
        }

        return response()->json([
            'message' => 'Peran anggota berhasil diperbarui.',
            'data' => $this->formatMember($result['member']),
        ]);
    }

    /**
     * Mengaktifkan atau menonaktifkan anggota.
     */
    public function updateStatus(
        Request $request,
        int $organization,
        int $member
    ): JsonResponse {
        $actor = $this->getAdministratorMembership(
            $request,
            $organization
        );

        if ($actor === null) {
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

        $result = DB::transaction(function () use (
            $organization,
            $member,
            $actor,
            $validated
        ) {
            $target = OrganizationMember::query()
                ->where('organization_id', $organization)
                ->whereKey($member)
                ->lockForUpdate()
                ->first();

            if ($target === null) {
                return [
                    'error' => 'Anggota tidak ditemukan.',
                    'status' => 404,
                ];
            }

            if ($target->is_owner) {
                return [
                    'error' => 'Status pemilik organisasi tidak dapat diubah.',
                    'status' => 422,
                ];
            }

            if ($target->status === $validated['status']) {
                return [
                    'error' => 'Anggota sudah memiliki status tersebut.',
                    'status' => 422,
                ];
            }

            if (
                $validated['status'] === 'inactive' &&
                $target->role === 'administrator'
            ) {
                $activeAdministrators = OrganizationMember::query()
                    ->where('organization_id', $organization)
                    ->where('role', 'administrator')
                    ->where('status', 'active')
                    ->count();

                if ($activeAdministrators <= 1) {
                    return [
                        'error' => 'Administrator aktif terakhir tidak dapat dinonaktifkan.',
                        'status' => 422,
                    ];
                }
            }

            $oldStatus = $target->status;

            $target->update([
                'status' => $validated['status'],
            ]);

            OrganizationActivity::create([
                'organization_id' => $organization,
                'actor_member_id' => $actor->id,
                'activity_type' => 'member_status_updated',
                'target_type' => 'organization_member',
                'target_id' => $target->id,
                'old_value' => [
                    'status' => $oldStatus,
                ],
                'new_value' => [
                    'status' => $target->status,
                ],
                'note' => $target->status === 'active'
                    ? 'Anggota organisasi diaktifkan kembali.'
                    : 'Anggota organisasi dinonaktifkan.',
            ]);

            return [
                'member' => $target->load('user'),
            ];
        });

        if (isset($result['error'])) {
            return response()->json([
                'message' => $result['error'],
            ], $result['status']);
        }

        return response()->json([
            'message' => $validated['status'] === 'active'
                ? 'Anggota berhasil diaktifkan kembali.'
                : 'Anggota berhasil dinonaktifkan.',
            'data' => $this->formatMember($result['member']),
        ]);
    }
}