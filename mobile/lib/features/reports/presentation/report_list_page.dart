import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/report.dart';
import 'report_provider.dart';

class ReportListPage extends ConsumerWidget {
  final int organizationId;

  const ReportListPage({super.key, required this.organizationId});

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

  String _formatDate(DateTime? date) {
    if (date == null) return '-';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  Future<void> _openCreatePage(BuildContext context, WidgetRef ref) async {
    final created = await context.push<bool>(
      '/organizations/$organizationId/reports/create',
    );

    if (created == true && context.mounted) {
      await ref.read(reportListProvider(organizationId).notifier).refresh();
    }
  }

  void _openDetailPage(BuildContext context, Report report) {
    context.push('/organizations/$organizationId/reports/${report.id}');
  }

  Widget _buildFilters(
    BuildContext context,
    WidgetRef ref,
    ReportListState state,
  ) {
    final notifier = ref.read(reportListProvider(organizationId).notifier);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filter Laporan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: state.selectedStatus ?? 'all',
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('Semua Status')),
                DropdownMenuItem(value: 'pending', child: Text('Menunggu')),
                DropdownMenuItem(
                  value: 'in_progress',
                  child: Text('Sedang Dikerjakan'),
                ),
                DropdownMenuItem(value: 'on_hold', child: Text('Ditunda')),
                DropdownMenuItem(value: 'completed', child: Text('Selesai')),
                DropdownMenuItem(
                  value: 'reopened',
                  child: Text('Dibuka Kembali'),
                ),
                DropdownMenuItem(value: 'rejected', child: Text('Ditolak')),
              ],
              onChanged: (value) {
                notifier.setStatus(value == 'all' ? null : value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: state.selectedPriority ?? 'all',
              decoration: const InputDecoration(
                labelText: 'Prioritas',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('Semua Prioritas')),
                DropdownMenuItem(value: 'low', child: Text('Rendah')),
                DropdownMenuItem(value: 'medium', child: Text('Sedang')),
                DropdownMenuItem(value: 'high', child: Text('Tinggi')),
                DropdownMenuItem(value: 'critical', child: Text('Kritis')),
              ],
              onChanged: (value) {
                notifier.setPriority(value == 'all' ? null : value);
              },
            ),
          ],
        ),
      ),
    );
  }

  
Widget _buildReportCard(BuildContext context, Report report) {
  final statusColor = _statusColor(report.status);
  final colorScheme = Theme.of(context).colorScheme;
  final locationName = report.locationName;

  Widget metadataItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }

  return Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => _openDetailPage(context, report),
      hoverColor: colorScheme.primary.withValues(alpha: 0.06),
      splashColor: colorScheme.primary.withValues(alpha: 0.10),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: nomor laporan dan status
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.reportNumber,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(report.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Konten utama
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        report.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              height: 1.35,
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 72,
                  height: 72,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ReportThumbnail(
                      organizationId: organizationId,
                      report: report,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 10),

            // Metadata laporan
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                metadataItem(
                  Icons.category_outlined,
                  report.categoryName ?? 'Tanpa kategori',
                ),
                metadataItem(
                  Icons.flag_outlined,
                  'Prioritas ${_priorityLabel(report.priority)}',
                ),
                if (locationName != null && locationName.isNotEmpty)
                  metadataItem(
                    Icons.location_on_outlined,
                    locationName,
                  ),
              ],
            ),

            const SizedBox(height: 11),

            // Footer: pelapor dan tanggal
            Row(
              children: [
                Icon(
                  Icons.person_outline,
                  size: 15,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    report.creatorName ?? 'Tidak diketahui',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Text(
                  _formatDate(report.createdAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(width: 5),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reportListProvider(organizationId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Kerusakan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.read(reportListProvider(organizationId).notifier).refresh();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(context, ref, state),
          Expanded(
            child: Builder(
              builder: (context) {
                if (state.isLoading && state.reports.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.error != null && state.reports.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Laporan gagal dimuat.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.error!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () {
                              ref
                                  .read(
                                    reportListProvider(organizationId).notifier,
                                  )
                                  .refresh();
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (state.reports.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () {
                      return ref
                          .read(reportListProvider(organizationId).notifier)
                          .refresh();
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 100),
                        Icon(
                          Icons.assignment_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Center(child: Text('Belum ada laporan kerusakan.')),
                      ],
                    ),
                  );
                }

                final pagination = state.pagination;

                final hasMore =
                    pagination != null &&
                    pagination.currentPage < pagination.lastPage;

                return RefreshIndicator(
                  onRefresh: () {
                    return ref
                        .read(reportListProvider(organizationId).notifier)
                        .refresh();
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount:
                        state.reports.length +
                        (hasMore || state.isLoadingMore || state.error != null
                            ? 1
                            : 0),
                    itemBuilder: (context, index) {
                      if (index < state.reports.length) {
                        return _buildReportCard(context, state.reports[index]);
                      }

                      if (state.error != null) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Text(
                                'Gagal memuat halaman berikutnya.',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  ref
                                      .read(
                                        reportListProvider(
                                          organizationId,
                                        ).notifier,
                                      )
                                      .loadMore();
                                },
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        );
                      }

                      if (state.isLoadingMore) {
                        return const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              ref
                                  .read(
                                    reportListProvider(organizationId).notifier,
                                  )
                                  .loadMore();
                            },
                            icon: const Icon(Icons.expand_more),
                            label: const Text('Muat Laporan Berikutnya'),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreatePage(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Buat Laporan'),
      ),
    );
  }
}

// Thumbnail lampiran gambar laporan
class ReportThumbnail extends ConsumerWidget {
  final int organizationId;
  final Report report;

  const ReportThumbnail({
    super.key,
    required this.organizationId,
    required this.report,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageAttachments = report.attachments
        .where((attachment) => attachment.mimeType.startsWith('image/'))
        .toList();

    Widget placeholder() {
      return Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.image_outlined, size: 32, color: Colors.grey),
      );
    }

    if (imageAttachments.isEmpty) {
      return placeholder();
    }

    final attachment = imageAttachments.first;

    final preview = ref.watch(
      reportAttachmentPreviewProvider((
        organizationId: organizationId,
        reportId: report.id,
        attachmentId: attachment.id,
      )),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 88,
        height: 88,
        child: preview.when(
          data: (bytes) {
            return Image.memory(
              bytes,
              width: 88,
              height: 88,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return placeholder();
              },
            );
          },
          loading: () {
            return Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          },
          error: (error, stackTrace) {
            return placeholder();
          },
        ),
      ),
    );
  }
}
