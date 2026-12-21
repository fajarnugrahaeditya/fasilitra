<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\OrganizationActivity;
use App\Models\OrganizationInvitation;
use App\Models\OrganizationMember;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class OrganizationInvitationController extends Controller
{
    /**
     * Memastikan user adalah administrator aktif organisasi.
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
     * Menampilkan undangan organisasi.
     */
    public function index(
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

        $invitations = OrganizationInvitation::query()
            ->where('organization_id', $organization)
            ->latest()
            ->get()
            ->map(function (OrganizationInvitation $invitation) {
                $status = 'active';

                if ($invitation->revoked_at !== null) {
                    $status = 'revoked';
                } elseif ($invitation->expires_at->isPast()) {
                    $status = 'expired';
                } elseif (
                    $invitation->used_count >= $invitation->max_uses
                ) {
                    $status = 'used';
                }

                return [
                    'id' => $invitation->id,
                    'role' => $invitation->role,
                    'max_uses' => $invitation->max_uses,
                    'used_count' => $invitation->used_count,
                    'expires_at' => $invitation->expires_at,
                    'revoked_at' => $invitation->revoked_at,
                    'status' => $status,
                    'created_at' => $invitation->created_at,
                ];
            });

        return response()->json([
            'message' => 'Daftar undangan berhasil diambil.',
            'data' => $invitations,
        ]);
    }

    /**
     * Membuat undangan baru.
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
            'role' => [
                'required',
                Rule::in(['technician', 'staff']),
            ],
            'max_uses' => [
                'required',
                'integer',
                'min:1',
                'max:1000',
            ],
            'expires_at' => [
                'required',
                'date',
                'after:now',
            ],
        ]);

        $plainCode = Str::upper(Str::random(16));

        $invitation = OrganizationInvitation::create([
            'organization_id' => $organization,
            'created_by_member_id' => $membership->id,
            'code_hash' => hash('sha256', $plainCode),
            'role' => $validated['role'],
            'max_uses' => $validated['max_uses'],
            'used_count' => 0,
            'expires_at' => $validated['expires_at'],
        ]);

        OrganizationActivity::create([
            'organization_id' => $organization,
            'actor_member_id' => $membership->id,
            'activity_type' => 'invitation_created',
            'target_type' => 'organization_invitation',
            'target_id' => $invitation->id,
            'old_value' => null,
            'new_value' => [
                'role' => $invitation->role,
                'max_uses' => $invitation->max_uses,
                'expires_at' => $invitation->expires_at,
            ],
            'note' => 'Undangan organisasi dibuat.',
        ]);

        return response()->json([
            'message' => 'Undangan berhasil dibuat.',
            'data' => [
                'id' => $invitation->id,
                'code' => $plainCode,
                'role' => $invitation->role,
                'max_uses' => $invitation->max_uses,
                'used_count' => $invitation->used_count,
                'expires_at' => $invitation->expires_at,
            ],
        ], 201);
    }

    /**
     * Mencabut undangan organisasi.
     */
    public function revoke(
        Request $request,
        int $organization,
        int $invitation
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

        $result = DB::transaction(function () use (
            $organization,
            $invitation,
            $membership
        ) {
            $record = OrganizationInvitation::query()
                ->where('organization_id', $organization)
                ->whereKey($invitation)
                ->lockForUpdate()
                ->first();

            if ($record === null) {
                return [
                    'error' => 'Undangan tidak ditemukan.',
                    'status' => 404,
                ];
            }

            if ($record->revoked_at !== null) {
                return [
                    'error' => 'Undangan sudah dicabut.',
                    'status' => 422,
                ];
            }

            if ($record->expires_at->isPast()) {
                return [
                    'error' => 'Undangan sudah kedaluwarsa.',
                    'status' => 422,
                ];
            }

            if ($record->used_count >= $record->max_uses) {
                return [
                    'error' => 'Batas penggunaan undangan sudah tercapai.',
                    'status' => 422,
                ];
            }

            $record->forceFill([
                'revoked_at' => now(),
            ])->save();

            OrganizationActivity::create([
                'organization_id' => $organization,
                'actor_member_id' => $membership->id,
                'activity_type' => 'invitation_revoked',
                'target_type' => 'organization_invitation',
                'target_id' => $record->id,
                'old_value' => [
                    'status' => 'active',
                ],
                'new_value' => [
                    'status' => 'revoked',
                    'revoked_at' => $record->revoked_at,
                ],
                'note' => 'Undangan organisasi dicabut.',
            ]);

            return [
                'invitation' => $record,
            ];
        });

        if (isset($result['error'])) {
            return response()->json([
                'message' => $result['error'],
            ], $result['status']);
        }

        return response()->json([
            'message' => 'Undangan berhasil dicabut.',
            'data' => [
                'id' => $result['invitation']->id,
                'status' => 'revoked',
                'revoked_at' => $result['invitation']->revoked_at,
            ],
        ]);
    }

    /**
     * Menggunakan kode undangan untuk bergabung ke organisasi.
     */
    public function join(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'code' => [
                'required',
                'string',
                'size:16',
                'alpha_num',
            ],
        ]);

        $codeHash = hash(
            'sha256',
            Str::upper($validated['code'])
        );

        $result = DB::transaction(function () use (
            $request,
            $codeHash
        ) {
            $invitation = OrganizationInvitation::query()
                ->where('code_hash', $codeHash)
                ->lockForUpdate()
                ->first();

            if ($invitation === null) {
                return [
                    'error' => 'Kode undangan tidak valid.',
                    'status' => 404,
                ];
            }

            if ($invitation->revoked_at !== null) {
                return [
                    'error' => 'Undangan sudah dicabut.',
                    'status' => 422,
                ];
            }

            if ($invitation->expires_at->isPast()) {
                return [
                    'error' => 'Undangan sudah kedaluwarsa.',
                    'status' => 422,
                ];
            }

            if ($invitation->used_count >= $invitation->max_uses) {
                return [
                    'error' => 'Batas penggunaan undangan sudah tercapai.',
                    'status' => 422,
                ];
            }

            $organization = Organization::query()
                ->whereKey($invitation->organization_id)
                ->where('is_active', true)
                ->first();

            if ($organization === null) {
                return [
                    'error' => 'Organisasi tidak aktif atau tidak ditemukan.',
                    'status' => 404,
                ];
            }

            $existingMembership = OrganizationMember::query()
                ->where('organization_id', $organization->id)
                ->where('user_id', $request->user()->id)
                ->lockForUpdate()
                ->first();

            if (
                $existingMembership !== null &&
                $existingMembership->status === 'active'
            ) {
                return [
                    'error' => 'Anda sudah menjadi anggota organisasi ini.',
                    'status' => 409,
                ];
            }

            if ($existingMembership !== null) {
                $existingMembership->update([
                    'role' => $invitation->role,
                    'is_owner' => false,
                    'status' => 'active',
                    'joined_at' => now(),
                ]);

                $member = $existingMembership;
            } else {
                $member = OrganizationMember::create([
                    'organization_id' => $organization->id,
                    'user_id' => $request->user()->id,
                    'role' => $invitation->role,
                    'is_owner' => false,
                    'status' => 'active',
                    'joined_at' => now(),
                ]);
            }

            $invitation->increment('used_count');

            OrganizationActivity::create([
                'organization_id' => $organization->id,
                'actor_member_id' => $member->id,
                'activity_type' => 'member_joined',
                'target_type' => 'organization_member',
                'target_id' => $member->id,
                'old_value' => null,
                'new_value' => [
                    'user_id' => $request->user()->id,
                    'role' => $member->role,
                ],
                'note' => 'Pengguna bergabung melalui undangan.',
            ]);

            return [
                'organization' => $organization,
                'member' => $member,
            ];
        });

        if (isset($result['error'])) {
            return response()->json([
                'message' => $result['error'],
            ], $result['status']);
        }

        return response()->json([
            'message' => 'Berhasil bergabung ke organisasi.',
            'data' => [
                'organization' => [
                    'id' => $result['organization']->id,
                    'name' => $result['organization']->name,
                    'slug' => $result['organization']->slug,
                    'type' => $result['organization']->type,
                ],
                'membership' => [
                    'id' => $result['member']->id,
                    'role' => $result['member']->role,
                    'is_owner' => $result['member']->is_owner,
                    'status' => $result['member']->status,
                    'joined_at' => $result['member']->joined_at,
                ],
            ],
        ], 201);
    }
}
