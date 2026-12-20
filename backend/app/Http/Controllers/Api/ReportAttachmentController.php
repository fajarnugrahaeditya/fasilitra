<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Organization;
use App\Models\OrganizationMember;
use App\Models\Report;
use App\Models\ReportActivity;
use App\Models\ReportAttachment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use RuntimeException;
use Throwable;

class ReportAttachmentController extends Controller
{
    /**
     * Upload lampiran laporan.
     */
    public function store(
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

        // Pastikan laporan berasal dari organisasi yang sama.
        $reportModel = Report::query()
            ->where('organization_id', $organizationModel->id)
            ->where('id', $report)
            ->firstOrFail();

        // Validasi lampiran.
        $validated = $request->validate([
            'attachment_type' => [
                'required',
                Rule::in(['issue', 'evidence']),
            ],
            'attachments' => [
                'required',
                'array',
                'min:1',
                'max:5',
            ],
            'attachments.*' => [
                'required',
                'file',
                'mimes:jpg,jpeg,png,webp,pdf',
                'max:5120',
            ],
        ]);

        $storedPaths = [];

        try {
            $attachments = DB::transaction(
                function () use (
                    $validated,
                    $reportModel,
                    $organizationModel,
                    $member,
                    &$storedPaths
                ) {
                    $createdAttachments = [];

                    foreach ($validated['attachments'] as $file) {
                        // Simpan file pada private storage.
                        $path = $file->store(
                            'reports/'.$reportModel->id.'/attachments',
                            'local'
                        );

                        if ($path === false) {
                            throw new RuntimeException(
                                'Gagal menyimpan file lampiran.'
                            );
                        }

                        $storedPaths[] = $path;

                        // Simpan informasi lampiran ke database.
                        $attachment = new ReportAttachment();

                        $attachment->forceFill([
                            'organization_id' => $organizationModel->id,
                            'report_id' => $reportModel->id,
                            'uploaded_by_member_id' => $member->id,
                            'attachment_type' => $validated['attachment_type'],
                            'file_path' => $path,
                            'original_name' => basename(
                                $file->getClientOriginalName()
                            ),
                            'mime_type' => $file->getMimeType()
                                ?? 'application/octet-stream',
                            'file_size' => $file->getSize(),
                        ]);

                        $attachment->save();

                        // Catat aktivitas upload lampiran.
                        ReportActivity::create([
                            'organization_id' => $organizationModel->id,
                            'report_id' => $reportModel->id,
                            'actor_member_id' => $member->id,
                            'activity_type' => 'attachment_uploaded',
                            'old_value' => null,
                            'new_value' => [
                                'attachment_id' => $attachment->id,
                                'original_name' => $attachment->original_name,
                                'attachment_type' => $attachment->attachment_type,
                                'mime_type' => $attachment->mime_type,
                                'file_size' => $attachment->file_size,
                            ],
                            'note' => 'Lampiran laporan diunggah.',
                        ]);

                        $createdAttachments[] = $attachment;
                    }

                    return $createdAttachments;
                }
            );
        } catch (Throwable $exception) {
            // Bersihkan file jika transaksi database gagal.
            if (!empty($storedPaths)) {
                Storage::disk('local')->delete($storedPaths);
            }

            throw $exception;
        }

        return response()->json([
            'message' => 'Lampiran laporan berhasil diunggah.',
            'data' => collect($attachments)
                ->map(function (ReportAttachment $attachment) {
                    return [
                        'id' => $attachment->id,
                        'attachment_type' => $attachment->attachment_type,
                        'original_name' => $attachment->original_name,
                        'mime_type' => $attachment->mime_type,
                        'file_size' => $attachment->file_size,
                        'created_at' => $attachment->created_at,
                    ];
                })
                ->values(),
        ], 201);
    }

    /**
     * Mengunduh lampiran laporan.
     */
    public function show(
        Request $request,
        int $organization,
        int $report,
        int $attachment
    ) {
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

        // Pastikan laporan berasal dari organisasi yang sama.
        $reportModel = Report::query()
            ->where('organization_id', $organizationModel->id)
            ->where('id', $report)
            ->firstOrFail();

        // Lampiran harus dimiliki laporan yang diminta.
        $attachmentModel = $reportModel->attachments()
            ->where('organization_id', $organizationModel->id)
            ->findOrFail($attachment);

        $disk = Storage::disk('local');

        if (!$disk->exists($attachmentModel->file_path)) {
            return response()->json([
                'message' => 'File lampiran tidak ditemukan.',
            ], 404);
        }

        return $disk->download(
            $attachmentModel->file_path,
            $attachmentModel->original_name,
            [
                'Content-Type' => $attachmentModel->mime_type,
            ]
        );
    }
}
