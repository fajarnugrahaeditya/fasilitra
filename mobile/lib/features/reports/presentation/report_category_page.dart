import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../organization/presentation/organization_provider.dart';
import '../data/models/report_category.dart';
import 'report_provider.dart';

class ReportCategoryPage extends ConsumerWidget {
  final int organizationId;

  const ReportCategoryPage({super.key, required this.organizationId});

  Future<void> _showCategoryForm(
    BuildContext context,
    WidgetRef ref, {
    ReportCategory? category,
  }) async {
    final nameController = TextEditingController(text: category?.name ?? '');
    final descriptionController = TextEditingController(
      text: category?.description ?? '',
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            category == null
                ? 'Tambah Kategori Laporan'
                : 'Edit Kategori Laporan',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Nama kategori',
                    hintText: 'Contoh: Elektrikal',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)',
                    hintText: 'Keterangan kategori laporan',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();

                if (name.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Nama kategori wajib diisi.')),
                  );
                  return;
                }

                final description = descriptionController.text.trim().isEmpty
                    ? null
                    : descriptionController.text.trim();

                try {
                  final repository = ref.read(reportRepositoryProvider);

                  if (category == null) {
                    await repository.createCategory(
                      organizationId: organizationId,
                      name: name,
                      description: description,
                    );
                  } else {
                    await repository.updateCategory(
                      organizationId: organizationId,
                      categoryId: category.id,
                      name: name,
                      description: description,
                    );
                  }

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (!dialogContext.mounted) return;

                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Gagal menyimpan kategori: $error')),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();

    if (result == true) {
      ref.invalidate(reportCategoryListProvider(organizationId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              category == null
                  ? 'Kategori berhasil ditambahkan.'
                  : 'Kategori berhasil diperbarui.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _updateCategoryStatus(
    BuildContext context,
    WidgetRef ref,
    ReportCategory category,
  ) async {
    final newStatus = category.isActive ? 'inactive' : 'active';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            category.isActive ? 'Nonaktifkan kategori?' : 'Aktifkan kategori?',
          ),
          content: Text(
            category.isActive
                ? 'Kategori "${category.name}" tidak akan tersedia '
                      'untuk laporan baru. Riwayat laporan tetap tersimpan.'
                : 'Kategori "${category.name}" akan tersedia kembali '
                      'untuk laporan baru.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, lanjutkan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await ref
          .read(reportRepositoryProvider)
          .updateCategoryStatus(
            organizationId: organizationId,
            categoryId: category.id,
            status: newStatus,
          );

      ref.invalidate(reportCategoryListProvider(organizationId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              category.isActive
                  ? 'Kategori berhasil dinonaktifkan.'
                  : 'Kategori berhasil diaktifkan.',
            ),
          ),
        );
      }
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status kategori: $error')),
      );
    }
  }

  Widget _categoryCard(
    BuildContext context,
    WidgetRef ref,
    ReportCategory category,
    bool canManage,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            category.isActive ? Icons.category_outlined : Icons.category,
          ),
        ),
        title: Text(
          category.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (category.description?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(category.description!),
            ],
            const SizedBox(height: 6),
            Chip(
              visualDensity: VisualDensity.compact,
              label: Text(category.isActive ? 'Aktif' : 'Nonaktif'),
              backgroundColor: category.isActive
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.15),
              side: BorderSide.none,
            ),
          ],
        ),
        isThreeLine: category.description?.isNotEmpty == true,
        trailing: canManage
            ? PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showCategoryForm(context, ref, category: category);
                  } else if (value == 'status') {
                    _updateCategoryStatus(context, ref, category);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'status',
                    child: ListTile(
                      leading: Icon(
                        category.isActive
                            ? Icons.block
                            : Icons.check_circle_outline,
                      ),
                      title: Text(
                        category.isActive ? 'Nonaktifkan' : 'Aktifkan',
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final organizationState = ref.watch(
      organizationDetailProvider(organizationId),
    );

    final categoryState = ref.watch(reportCategoryListProvider(organizationId));

    final canManage = organizationState.valueOrNull?.role == 'administrator';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori Laporan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(reportCategoryListProvider(organizationId));
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: categoryState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                const Text(
                  'Kategori laporan gagal dimuat.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(reportCategoryListProvider(organizationId));
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (categories) {
          if (categories.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.category_outlined,
                      size: 56,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Belum ada kategori laporan.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      canManage
                          ? 'Tambahkan kategori agar anggota dapat '
                                'membuat laporan.'
                          : 'Administrator belum menambahkan kategori '
                                'untuk organisasi ini.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(reportCategoryListProvider(organizationId));
              await ref.read(reportCategoryListProvider(organizationId).future);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '${categories.length} kategori laporan',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                ...categories.map(
                  (category) =>
                      _categoryCard(context, ref, category, canManage),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () {
                _showCategoryForm(context, ref);
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Kategori'),
            )
          : null,
    );
  }
}
