<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\OrganizationActivity;
use App\Models\OrganizationMember;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class OrganizationController extends Controller
{
    /**
     * Menampilkan organisasi tempat user menjadi anggota aktif.
     */
    public function index(Request $request): JsonResponse
    {
        $memberships = OrganizationMember::query()
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->whereHas('organization', function ($query) {
                $query->where('is_active', true);
            })
            ->with('organization')
            ->orderByDesc('joined_at')
            ->get();

        $organizations = $memberships->map(function ($member) {
            return [
                'id' => $member->organization->id,
                'name' => $member->organization->name,
                'slug' => $member->organization->slug,
                'type' => $member->organization->type,
                'description' => $member->organization->description,
                'logo_path' => $member->organization->logo_path,
                'role' => $member->role,
                'is_owner' => $member->is_owner,
                'joined_at' => $member->joined_at,
            ];
        });

        return response()->json([
            'message' => 'Daftar organisasi berhasil diambil.',
            'data' => $organizations,
        ]);
    }

    /**
     * Membuat organisasi baru.
     * Pembuat otomatis menjadi Owner.
     */
    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => [
                'required',
                'string',
                'max:255',
            ],
            'type' => [
                'required',
                Rule::in([
                    'company',
                    'community',
                    'campus',
                    'other',
                ]),
            ],
            'description' => [
                'nullable',
                'string',
            ],
        ]);

        $organization = DB::transaction(function () use (
            $validated,
            $request
        ) {
            $baseSlug = Str::slug($validated['name']);

            if ($baseSlug === '') {
                $baseSlug = 'organization';
            }

            $slug = $baseSlug;
            $suffix = 2;

            while (Organization::where('slug', $slug)->exists()) {
                $slug = $baseSlug . '-' . $suffix;
                $suffix++;
            }

            $organization = Organization::create([
                'created_by' => $request->user()->id,
                'name' => $validated['name'],
                'slug' => $slug,
                'type' => $validated['type'],
                'description' => $validated['description'] ?? null,
                'is_active' => true,
            ]);

            $member = OrganizationMember::create([
                'organization_id' => $organization->id,
                'user_id' => $request->user()->id,
                'role' => 'administrator',
                'is_owner' => true,
                'status' => 'active',
                'joined_at' => now(),
            ]);

            OrganizationActivity::create([
                'organization_id' => $organization->id,
                'actor_member_id' => $member->id,
                'activity_type' => 'organization_created',
                'target_type' => 'organization',
                'target_id' => $organization->id,
                'old_value' => null,
                'new_value' => [
                    'name' => $organization->name,
                    'slug' => $organization->slug,
                    'type' => $organization->type,
                ],
                'note' => 'Organisasi berhasil dibuat.',
            ]);

            return $organization;
        });

        $membership = OrganizationMember::query()
            ->where('organization_id', $organization->id)
            ->where('user_id', $request->user()->id)
            ->firstOrFail();

        return response()->json([
            'message' => 'Organisasi berhasil dibuat.',
            'data' => [
                'id' => $organization->id,
                'name' => $organization->name,
                'slug' => $organization->slug,
                'type' => $organization->type,
                'description' => $organization->description,
                'role' => $membership->role,
                'is_owner' => $membership->is_owner,
                'joined_at' => $membership->joined_at,
            ],
        ], 201);
    }

    /**
     * Menampilkan detail organisasi untuk anggota aktif.
     */
    public function show(
        Request $request,
        int $organization
    ): JsonResponse {
        $membership = OrganizationMember::query()
            ->where('organization_id', $organization)
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->with('organization')
            ->first();

        if (
            $membership === null ||
            ! $membership->organization->is_active
        ) {
            return response()->json([
                'message' => 'Organisasi tidak ditemukan atau akses ditolak.',
            ], 404);
        }

        $organizationData = $membership->organization;

        return response()->json([
            'message' => 'Detail organisasi berhasil diambil.',
            'data' => [
                'id' => $organizationData->id,
                'name' => $organizationData->name,
                'slug' => $organizationData->slug,
                'type' => $organizationData->type,
                'description' => $organizationData->description,
                'logo_path' => $organizationData->logo_path,
                'created_by' => $organizationData->created_by,
                'is_active' => $organizationData->is_active,
                'role' => $membership->role,
                'is_owner' => $membership->is_owner,
                'joined_at' => $membership->joined_at,
                'created_at' => $organizationData->created_at,
            ],
        ]);
    }
}
