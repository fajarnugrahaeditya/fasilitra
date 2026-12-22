import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/report.dart';
import 'report_provider.dart';

class ReportListPage extends ConsumerWidget {
  final int organizationId;

  const ReportListPage({
    super.key,
    required this.organizationId,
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

  Future<void> _openCreatePage(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final created = await context.push<bool>(
      '/organizations/$organizationId/reports/create',
    );

    if (created == true && context.mounted) {
      await ref
          .read(reportListProvider(organizationId).notifier)
          .refresh();
    }
  }

  void _openDetailPage(
    BuildContext context,
    Report report,
  ) {
    context.push(
      '/organizations/$organizationId/reports/${report.id}',
    );
  }

  Widget _buildFilters(
    BuildContext context,
    WidgetRef ref,
    ReportListState state,
  ) {
    final notifier = ref.read(
      reportListProvider(organizationId).notifier,
    );

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filter Laporan',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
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
                DropdownMenuItem(
                  value: 'all',
                  child: Text('Semua Status'),
                ),
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('Menunggu'),
                ),
                DropdownMenuItem(
                  value: 'in_progress',
                  child: Text('Sedang Dikerjakan'),
                ),
                DropdownMenuItem(
                  value: 'on_hold',
                  child: Text('Ditunda'),
                ),
                DropdownMenuItem(
                  value: 'completed',
                  child: Text('Selesai'),
                ),
                DropdownMenuItem(
                  value: 'reopened',
                  child: Text('Dibuka Kembali'),
                ),
                DropdownMenuItem(
                  value: 'rejected',
                  child: Text('Ditolak'),
                ),
              ],
              onChanged: (value) {
                notifier.setStatus(
                  value == 'all' ? null : value,
                );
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
                DropdownMenuItem(
                  value: 'all',
                  child: Text('Semua Prioritas'),
                ),
                DropdownMenuItem(
                  value: 'low',
                  child: Text('Rendah'),
                ),
                DropdownMenuItem(
                  value: 'medium',
                  child: Text('Sedang'),
                ),
                DropdownMenuItem(
                  value: 'high',
                  child: Text('Tinggi'),
                ),
                DropdownMenuItem(
                  value: 'critical',
                  child: Text('Kritis'),
                ),
              ],
              onChanged: (value) {
                notifier.setPriority(
                  value == 'all' ? null : value,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(
    BuildContext context,
    Report report,
  ) {
    final statusColor = _statusColor(report.status);

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 6,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetailPage(context, report),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.reportNumber,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _statusLabel(report.status),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                report.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                report.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              const Divider(),
              Row(
                children: [
                  const Icon(
                    Icons.category_outlined,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      report.categoryName ?? 'Tanpa kategori',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.flag_outlined,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Prioritas: ${_priorityLabel(report.priority)}',
                  ),
                ],
              ),
              if (report.locationName != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        report.locationName!,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      report.creatorName ?? 'Tidak diketahui',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    _formatDate(report.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat Detail',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      reportListProvider(organizationId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Kerusakan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref
                  .read(reportListProvider(organizationId).notifier)
                  .refresh();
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
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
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
                                    reportListProvider(organizationId)
                                        .notifier,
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
                          .read(
                            reportListProvider(organizationId).notifier,
                          )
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
                        Center(
                          child: Text(
                            'Belum ada laporan kerusakan.',
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final pagination = state.pagination;

                final hasMore = pagination != null &&
                    pagination.currentPage < pagination.lastPage;

                return RefreshIndicator(
                  onRefresh: () {
                    return ref
                        .read(
                          reportListProvider(organizationId).notifier,
                        )
                        .refresh();
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: state.reports.length +
                        (hasMore ||
                                state.isLoadingMore ||
                                state.error != null
                            ? 1
                            : 0),
                    itemBuilder: (context, index) {
                      if (index < state.reports.length) {
                        return _buildReportCard(
                          context,
                          state.reports[index],
                        );
                      }

                      if (state.error != null) {
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Text(
                                'Gagal memuat halaman berikutnya.',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .error,
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  ref
                                      .read(
                                        reportListProvider(organizationId)
                                            .notifier,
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
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              ref
                                  .read(
                                    reportListProvider(organizationId)
                                        .notifier,
                                  )
                                  .loadMore();
                            },
                            icon: const Icon(Icons.expand_more),
                            label: const Text(
                              'Muat Laporan Berikutnya',
                            ),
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
