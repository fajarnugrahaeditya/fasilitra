<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\OrganizationMember;
use App\Models\Report;
use App\Models\ReportActivity;
use App\Services\ReportNumberService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;

class ReportController extends Controller
{
    /**
     * Menampilkan daftar laporan dalam organisasi.
     */
    public function index(
        Request $request,
        int $organization
    ): JsonResponse {
        $organizationModel = Organization::query()
            ->findOrFail($organization);

        // Pastikan user merupakan anggota aktif organisasi.
        $member = OrganizationMember::query()
            ->where('organization_id', $organizationModel->id)
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->first();

        if ($member === null) {
            return response()->json([
                'message' => 'Anda bukan anggota aktif organisasi ini.',
            ], 403);
        }

        // Validasi filter laporan.
        $validated = Validator::make($request->query(), [
            'status' => [
                'sometimes',
                'nullable',
                Rule::in([
                    'pending',
                    'in_progress',
                    'on_hold',
                    'completed',
                    'reopened',
                    'rejected',
                ]),
            ],
            'priority' => [
                'sometimes',
                'nullable',
                Rule::in([
                    'low',
                    'medium',
                    'high',
                    'critical',
                ]),
            ],
            'per_page' => [
                'sometimes',
                'integer',
                'min:1',
                'max:100',
            ],
        ])->validate();

        $query = Report::query()
            ->where('organization_id', $organizationModel->id)
            ->with([
                'category:id,name',
                'facility:id,name,code',
                'location:id,name',
                'creator.user:id,name,email',
                'assignedTo.user:id,name,email',
                 'attachments:id,report_id,attachment_type,original_name,mime_type,file_size,created_at',
            ]);

        if (!empty($validated['status'])) {
            $query->where('status', $validated['status']);
        }

        if (!empty($validated['priority'])) {
            $query->where('priority', $validated['priority']);
        }

        $reports = $query
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate($validated['per_page'] ?? 15);

        return response()->json([
            'message' => 'Daftar laporan berhasil diambil.',
            'data' => $reports->items(),
            'meta' => [
                'current_page' => $reports->currentPage(),
                'last_page' => $reports->lastPage(),
                'per_page' => $reports->perPage(),
                'total' => $reports->total(),
            ],
        ]);
    }

    /**
     * Menampilkan detail laporan dalam organisasi.
     */
    public function show(
        Request $request,
        int $organization,
        int $report
    ): JsonResponse {
        $organizationModel = Organization::query()
            ->findOrFail($organization);

        // Pastikan user merupakan anggota aktif organisasi.
        $member = OrganizationMember::query()
            ->where('organization_id', $organizationModel->id)
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->first();

        if ($member === null) {
            return response()->json([
                'message' => 'Anda bukan anggota aktif organisasi ini.',
            ], 403);
        }

        // Ambil laporan berdasarkan organisasi dan ID laporan.
        $reportData = Report::query()
            ->where('organization_id', $organizationModel->id)
            ->where('id', $report)
            ->with([
                'category:id,name',
                'facility:id,name,code',
                'location:id,name',
                'creator.user:id,name,email',
                'assignedTo.user:id,name,email',
                'attachments',
                'activities.actor.user:id,name',
            ])
            ->firstOrFail();

        return response()->json([
            'message' => 'Detail laporan berhasil diambil.',
            'data' => $reportData,
        ]);
    }

    /**
     * Membuat laporan baru.
     */
    public function store(
        Request $request,
        int $organization,
        ReportNumberService $reportNumberService
    ): JsonResponse {
        $organizationModel = Organization::query()
            ->findOrFail($organization);

        // Pastikan user merupakan anggota aktif organisasi.
        $member = OrganizationMember::query()
            ->where('organization_id', $organizationModel->id)
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->first();

        if ($member === null) {
            return response()->json([
                'message' => 'Anda bukan anggota aktif organisasi ini.',
            ], 403);
        }

        // Validasi data laporan.
        $validated = Validator::make($request->all(), [
            'category_id' => [
                'required',
                'integer',
                Rule::exists('report_categories', 'id')
                    ->where('organization_id', $organizationModel->id)
                    ->where('is_active', true),
            ],
            'facility_id' => [
                'nullable',
                'integer',
                Rule::exists('facilities', 'id')
                    ->where('organization_id', $organizationModel->id)
                    ->where('is_active', true),
            ],
            'location_id' => [
                'nullable',
                'integer',
                Rule::exists('locations', 'id')
                    ->where('organization_id', $organizationModel->id)
                    ->where('is_active', true),
            ],
            'title' => [
                'required',
                'string',
                'max:255',
            ],
            'description' => [
                'required',
                'string',
            ],
            'priority' => [
                'sometimes',
                'required',
                Rule::in([
                    'low',
                    'medium',
                    'high',
                    'critical',
                ]),
            ],
        ])->validate();

        // Pembuatan laporan dan pencatatan aktivitas
        // dilakukan dalam transaksi database yang sama.
        $report = $reportNumberService->withNextNumber(
            $organizationModel,
            function (string $reportNumber) use (
                $organizationModel,
                $member,
                $validated
            ): Report {
                $report = new Report();

                $report->forceFill([
                    'organization_id' => $organizationModel->id,
                    'created_by_member_id' => $member->id,
                    'report_number' => $reportNumber,
                    'category_id' => $validated['category_id'],
                    'facility_id' => $validated['facility_id'] ?? null,
                    'location_id' => $validated['location_id'] ?? null,
                    'title' => $validated['title'],
                    'description' => $validated['description'],
                    'priority' => $validated['priority'] ?? 'medium',
                    'status' => 'pending',
                ]);

                $report->save();

                // Catat aktivitas awal laporan.
                ReportActivity::create([
                    'organization_id' => $organizationModel->id,
                    'report_id' => $report->id,
                    'actor_member_id' => $member->id,
                    'activity_type' => 'report_created',
                    'old_value' => null,
                    'new_value' => [
                        'report_number' => $report->report_number,
                        'title' => $report->title,
                        'priority' => $report->priority,
                        'status' => $report->status,
                    ],
                    'note' => 'Laporan dibuat.',
                ]);

                return $report;
            }
        );

        return response()->json([
            'message' => 'Laporan berhasil dibuat.',
            'data' => $report,
        ], 201);
    }
}
