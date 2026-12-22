import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../data/models/report.dart';
import '../data/models/report_activity.dart';
import '../data/models/report_attachment.dart';
import 'report_provider.dart';

class ReportDetailPage extends ConsumerWidget {
  final int organizationId;
  final int reportId;

  const ReportDetailPage({
    super.key,
    required this.organizationId,
    required this.reportId,
  });

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'in_progress':
        return 'Sedang Dikerjakan';
      case 'on_hold':
        return 'Ditunda';
      case 'completed':
        return 'Selesai';
      case 'reopened':
        return 'Dibuka Kembali';
      case 'rejected':
        return 'Ditolak';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'in_progress':
        return Colors.blue;
      case 'on_hold':
        return Colors.grey;
      case 'completed':
        return Colors.green;
      case 'reopened':
        return Colors.purple;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _priorityLabel(String priority) {
    switch (priority) {
      case 'low':
        return 'Rendah';
      case 'medium':
        return 'Sedang';
      case 'high':
        return 'Tinggi';
      case 'critical':
        return 'Kritis';
      default:
        return priority;
    }
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.blue;
      case 'high':
        return Colors.orange;
      case 'critical':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  String _activityLabel(String type) {
    switch (type) {
      case 'created':
        return 'Laporan dibuat';
      case 'status_changed':
        return 'Status diperbarui';
      case 'priority_changed':
        return 'Prioritas diperbarui';
      case 'assigned':
        return 'Petugas ditugaskan';
      case 'attachment_uploaded':
        return 'Lampiran ditambahkan';
      case 'completed':
        return 'Laporan diselesaikan';
      case 'reopened':
        return 'Laporan dibuka kembali';
      case 'rejected':
        return 'Laporan ditolak';
      default:
        return type.replaceAll('_', ' ');
    }
  }

  Widget _buildSectionTitle(BuildContext context, String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value, {
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: Colors.grey),
            const SizedBox(width: 10),
          ],
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportInformation(BuildContext context, Report report) {
    final statusColor = _statusColor(report.status);
    final priorityColor = _priorityColor(report.priority);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(
              context,
              'Informasi Laporan',
              Icons.assignment_outlined,
            ),
            Text(
              report.reportNumber,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              report.title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: Icon(Icons.circle, size: 10, color: statusColor),
                  label: Text(_statusLabel(report.status)),
                  side: BorderSide(color: statusColor.withValues(alpha: 0.4)),
                ),
                Chip(
                  avatar: Icon(
                    Icons.flag_outlined,
                    size: 16,
                    color: priorityColor,
                  ),
                  label: Text(_priorityLabel(report.priority)),
                  side: BorderSide(color: priorityColor.withValues(alpha: 0.4)),
                ),
              ],
            ),
            const Divider(height: 24),
            const Text(
              'Deskripsi',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(report.description),
            const SizedBox(height: 16),
            _buildInfoRow(
              context,
              'Kategori',
              report.categoryName ?? 'Tanpa kategori',
              icon: Icons.category_outlined,
            ),
            _buildInfoRow(
              context,
              'Fasilitas',
              report.facilityName ?? 'Tidak ditentukan',
              icon: Icons.domain_outlined,
            ),
            _buildInfoRow(
              context,
              'Lokasi',
              report.locationName ?? 'Tidak ditentukan',
              icon: Icons.location_on_outlined,
            ),
            _buildInfoRow(
              context,
              'Pelapor',
              report.creatorName ?? 'Tidak diketahui',
              icon: Icons.person_outline,
            ),
            _buildInfoRow(
              context,
              'Petugas',
              report.assignedToName ?? 'Belum ditugaskan',
              icon: Icons.engineering_outlined,
            ),
            _buildInfoRow(
              context,
              'Dibuat',
              _formatDate(report.createdAt),
              icon: Icons.calendar_today_outlined,
            ),
            if (report.completedAt != null)
              _buildInfoRow(
                context,
                'Diselesaikan',
                _formatDate(report.completedAt),
                icon: Icons.check_circle_outline,
              ),
            if (report.reopenedAt != null)
              _buildInfoRow(
                context,
                'Dibuka kembali',
                _formatDate(report.reopenedAt),
                icon: Icons.refresh,
              ),
            if (report.reopenCount > 0)
              _buildInfoRow(
                context,
                'Jumlah dibuka ulang',
                report.reopenCount.toString(),
              ),
            if (report.rejectionReason != null &&
                report.rejectionReason!.isNotEmpty) ...[
              const Divider(height: 24),
              const Text(
                'Alasan Penolakan',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(report.rejectionReason!),
            ],
            if (report.reopenReason != null &&
                report.reopenReason!.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Alasan Dibuka Kembali',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(report.reopenReason!),
            ],
          ],
        ),
      ),
    );
  }

  // Mengambil bytes lampiran melalui API yang sudah menggunakan token Sanctum.
  Future<Uint8List?> _getAttachmentBytes(
    BuildContext context,
    WidgetRef ref,
    ReportAttachment attachment,
  ) async {
    try {
      return await ref.read(
        reportAttachmentPreviewProvider((
          organizationId: organizationId,
          reportId: reportId,
          attachmentId: attachment.id,
        )).future,
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Gagal mengambil lampiran: $error'),
              backgroundColor: Colors.red,
            ),
          );
      }

      return null;
    }
  }

  // Preview gambar atau PDF.
  Future<void> _previewAttachment(
    BuildContext context,
    WidgetRef ref,
    ReportAttachment attachment,
  ) async {
    final bytes = await _getAttachmentBytes(context, ref, attachment);

    if (bytes == null || !context.mounted) return;

    final isPdf = attachment.mimeType == 'application/pdf';
    final isImage = attachment.mimeType.startsWith('image/');

    if (!isPdf && !isImage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Format lampiran tidak didukung untuk preview.'),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final screenSize = MediaQuery.sizeOf(dialogContext);

        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: SizedBox(
            width: screenSize.width > 950 ? 900 : screenSize.width,
            height: screenSize.height * 0.85,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          attachment.originalName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(dialogContext).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: isPdf
                      ? SfPdfViewer.memory(bytes)
                      : InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 5,
                          child: Center(
                            child: Image.memory(
                              bytes,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const Text('Gambar gagal ditampilkan.');
                              },
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Download lampiran ke perangkat pengguna.
  Future<void> _downloadAttachment(
    BuildContext context,
    WidgetRef ref,
    ReportAttachment attachment,
  ) async {
    final bytes = await _getAttachmentBytes(context, ref, attachment);

    if (bytes == null || !context.mounted) return;

    try {
      await FileSaver.instance.saveFile(
        name: attachment.originalName,
        bytes: bytes,
        mimeType: MimeType.custom,
        customMimeType: attachment.mimeType,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${attachment.originalName} berhasil disimpan.'),
            backgroundColor: Colors.green,
          ),
        );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan lampiran: $error'),
            backgroundColor: Colors.red,
          ),
        );
    }
  }

  Widget _buildAttachments(
    BuildContext context,
    WidgetRef ref,
    List<ReportAttachment> attachments,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(
              context,
              'Lampiran (${attachments.length})',
              Icons.attach_file,
            ),
            if (attachments.isEmpty)
              const Text(
                'Belum ada lampiran.',
                style: TextStyle(color: Colors.grey),
              )
            else
              ...attachments.map((attachment) {
                final isPdf = attachment.mimeType == 'application/pdf';
                final isImage = attachment.mimeType.startsWith('image/');
                final canPreview = isPdf || isImage;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    isPdf ? Icons.picture_as_pdf : Icons.image_outlined,
                    color: isPdf ? Colors.red : Colors.blue,
                    size: 30,
                  ),
                  title: Text(
                    attachment.originalName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${attachment.attachmentType == 'issue' ? 'Bukti kerusakan' : 'Bukti pendukung'}'
                    ' • ${attachment.formattedFileSize}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canPreview)
                        IconButton(
                          tooltip: 'Preview lampiran',
                          onPressed: () {
                            _previewAttachment(context, ref, attachment);
                          },
                          icon: const Icon(Icons.visibility_outlined),
                        ),
                      IconButton(
                        tooltip: 'Download lampiran',
                        onPressed: () {
                          _downloadAttachment(context, ref, attachment);
                        },
                        icon: const Icon(Icons.download_outlined),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline(BuildContext context, List<ReportActivity> activities) {
    final sortedActivities = [...activities]
      ..sort((a, b) {
        final aDate = a.createdAt;
        final bDate = b.createdAt;

        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;

        return bDate.compareTo(aDate);
      });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(context, 'Riwayat Aktivitas', Icons.history),
            if (sortedActivities.isEmpty)
              const Text(
                'Belum ada riwayat aktivitas.',
                style: TextStyle(color: Colors.grey),
              )
            else
              ...sortedActivities.map((activity) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.circle, size: 10, color: Colors.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _activityLabel(activity.activityType),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              activity.actorName ?? 'Sistem',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (activity.note != null &&
                                activity.note!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(activity.note!),
                            ],
                            if (activity.oldValue != null ||
                                activity.newValue != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${activity.oldValue ?? '-'}'
                                ' → ${activity.newValue ?? '-'}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 4),
                            Text(
                              _formatDate(activity.createdAt),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, Report report) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildReportInformation(context, report),
        const SizedBox(height: 12),
        _buildAttachments(context, ref, report.attachments),
        const SizedBox(height: 12),
        _buildTimeline(context, report.activities),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(
      reportDetailProvider((
        organizationId: organizationId,
        reportId: reportId,
      )),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Laporan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(
                reportDetailProvider((
                  organizationId: organizationId,
                  reportId: reportId,
                )),
              );
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Detail laporan gagal dimuat.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(
                      reportDetailProvider((
                        organizationId: organizationId,
                        reportId: reportId,
                      )),
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (report) => _buildContent(context, ref, report),
      ),
    );
  }
}
