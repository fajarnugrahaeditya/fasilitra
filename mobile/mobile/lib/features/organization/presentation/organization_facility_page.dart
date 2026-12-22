import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/facility_category.dart';
import '../data/models/organization_facility.dart';
import '../data/models/organization_location.dart';
import 'organization_facility_provider.dart';
import 'organization_location_provider.dart';
import 'organization_provider.dart';

class OrganizationFacilityPage extends ConsumerWidget {
  final int organizationId;

  const OrganizationFacilityPage({super.key, required this.organizationId});

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
    }

    return 'Terjadi kesalahan. Silakan coba kembali.';
  }

  String _conditionLabel(String condition) {
    switch (condition) {
      case 'good':
        return 'Baik';
      case 'needs_repair':
        return 'Perlu Perbaikan';
      case 'damaged':
        return 'Rusak';
      default:
        return condition;
    }
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(facilityCategoryListProvider(organizationId));
    ref.invalidate(organizationFacilityListProvider(organizationId));
  }

  Future<void> _showCategoryForm(
    BuildContext context,
    WidgetRef ref, {
    FacilityCategory? category,
  }) async {
    final nameController = TextEditingController(text: category?.name ?? '');
    final descriptionController = TextEditingController(
      text: category?.description ?? '',
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(category == null ? 'Tambah Kategori' : 'Edit Kategori'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama kategori',
                    hintText: 'Contoh: Elektronik',
                  ),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    hintText: 'Deskripsi kategori (opsional)',
                  ),
                  maxLines: 3,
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

                try {
                  final repository = ref.read(
                    organizationFacilityRepositoryProvider,
                  );

                  final description = descriptionController.text.trim().isEmpty
                      ? null
                      : descriptionController.text.trim();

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

                  ScaffoldMessenger.of(
                    dialogContext,
                  ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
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

    if (result == true && context.mounted) {
      ref.invalidate(facilityCategoryListProvider(organizationId));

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

  Future<void> _updateCategoryStatus(
    BuildContext context,
    WidgetRef ref,
    FacilityCategory category,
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
                ? 'Kategori "${category.name}" akan dinonaktifkan. '
                      'Pastikan tidak ada fasilitas aktif di dalamnya.'
                : 'Kategori "${category.name}" akan diaktifkan kembali.',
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

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(organizationFacilityRepositoryProvider)
          .updateCategoryStatus(
            organizationId: organizationId,
            categoryId: category.id,
            status: newStatus,
          );

      ref.invalidate(facilityCategoryListProvider(organizationId));

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'active'
                ? 'Kategori berhasil diaktifkan.'
                : 'Kategori berhasil dinonaktifkan.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    }
  }

  Future<void> _showFacilityForm(
    BuildContext context,
    WidgetRef ref, {
    OrganizationFacility? facility,
    required List<FacilityCategory> categories,
    required List<OrganizationLocation> locations,
  }) async {
    final activeCategories = categories.where((item) => item.isActive).toList();

    final activeLocations = locations.where((item) => item.isActive).toList();

    if (activeCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan kategori aktif terlebih dahulu.'),
        ),
      );
      return;
    }

    final codeController = TextEditingController(text: facility?.code ?? '');
    final nameController = TextEditingController(text: facility?.name ?? '');
    final descriptionController = TextEditingController(
      text: facility?.description ?? '',
    );

    int? selectedCategoryId = facility?.categoryId;
    int? selectedLocationId = facility?.locationId;
    String selectedCondition = facility?.condition ?? 'good';

    if (!activeCategories.any((item) => item.id == selectedCategoryId)) {
      selectedCategoryId = activeCategories.first.id;
    }

    if (selectedLocationId != null &&
        !activeLocations.any((item) => item.id == selectedLocationId)) {
      selectedLocationId = null;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                facility == null ? 'Tambah Fasilitas' : 'Edit Fasilitas',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: codeController,
                      decoration: const InputDecoration(
                        labelText: 'Kode fasilitas',
                        hintText: 'Contoh: FAS-001',
                      ),
                      textCapitalization: TextCapitalization.characters,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama fasilitas',
                        hintText: 'Contoh: Laptop',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      initialValue: selectedCategoryId,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: activeCategories.map((item) {
                        return DropdownMenuItem<int>(
                          value: item.id,
                          child: Text(item.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedCategoryId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int?>(
                      initialValue: selectedLocationId,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi',
                        helperText: 'Boleh dikosongkan.',
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Tidak ada lokasi'),
                        ),
                        ...activeLocations.map((item) {
                          return DropdownMenuItem<int?>(
                            value: item.id,
                            child: Text(item.name),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedLocationId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCondition,
                      decoration: const InputDecoration(labelText: 'Kondisi'),
                      items: const [
                        DropdownMenuItem(value: 'good', child: Text('Baik')),
                        DropdownMenuItem(
                          value: 'needs_repair',
                          child: Text('Perlu Perbaikan'),
                        ),
                        DropdownMenuItem(
                          value: 'damaged',
                          child: Text('Rusak'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;

                        setDialogState(() {
                          selectedCondition = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi',
                        hintText: 'Deskripsi fasilitas (opsional)',
                      ),
                      maxLines: 3,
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
                    final code = codeController.text.trim();
                    final name = nameController.text.trim();

                    if (code.isEmpty || name.isEmpty) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('Kode dan nama fasilitas wajib diisi.'),
                        ),
                      );
                      return;
                    }

                    try {
                      final repository = ref.read(
                        organizationFacilityRepositoryProvider,
                      );

                      final description =
                          descriptionController.text.trim().isEmpty
                          ? null
                          : descriptionController.text.trim();

                      if (facility == null) {
                        await repository.createFacility(
                          organizationId: organizationId,
                          categoryId: selectedCategoryId!,
                          locationId: selectedLocationId,
                          code: code,
                          name: name,
                          description: description,
                          condition: selectedCondition,
                        );
                      } else {
                        await repository.updateFacility(
                          organizationId: organizationId,
                          facilityId: facility.id,
                          categoryId: selectedCategoryId!,
                          locationId: selectedLocationId,
                          code: code,
                          name: name,
                          description: description,
                          condition: selectedCondition,
                        );
                      }

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (error) {
                      if (!dialogContext.mounted) return;

                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text(_errorMessage(error))),
                      );
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    codeController.dispose();
    nameController.dispose();
    descriptionController.dispose();

    if (result == true && context.mounted) {
      ref.invalidate(organizationFacilityListProvider(organizationId));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            facility == null
                ? 'Fasilitas berhasil ditambahkan.'
                : 'Fasilitas berhasil diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _updateFacilityStatus(
    BuildContext context,
    WidgetRef ref,
    OrganizationFacility facility,
  ) async {
    final newStatus = facility.isActive ? 'inactive' : 'active';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            facility.isActive
                ? 'Nonaktifkan fasilitas?'
                : 'Aktifkan fasilitas?',
          ),
          content: Text(
            facility.isActive
                ? 'Fasilitas "${facility.name}" akan dinonaktifkan.'
                : 'Fasilitas "${facility.name}" akan diaktifkan kembali.',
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

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(organizationFacilityRepositoryProvider)
          .updateFacilityStatus(
            organizationId: organizationId,
            facilityId: facility.id,
            status: newStatus,
          );

      ref.invalidate(organizationFacilityListProvider(organizationId));

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'active'
                ? 'Fasilitas berhasil diaktifkan.'
                : 'Fasilitas berhasil dinonaktifkan.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    }
  }

  Widget _categoryTile(
    BuildContext context,
    WidgetRef ref,
    FacilityCategory category,
    bool canManage,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.category_outlined)),
        title: Text(
          category.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (category.description?.isNotEmpty == true)
              Text(category.description!),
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

  Widget _facilityTile(
    BuildContext context,
    WidgetRef ref,
    OrganizationFacility facility,
    bool canManage,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            facility.condition == 'good'
                ? Icons.check_circle_outline
                : facility.condition == 'needs_repair'
                ? Icons.build_outlined
                : Icons.warning_amber_outlined,
          ),
        ),
        title: Text(
          facility.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kode: ${facility.code}'),
            Text('Kategori: ${facility.categoryName ?? '-'}'),
            Text('Lokasi: ${facility.locationName ?? 'Tidak ditentukan'}'),
            Text('Kondisi: ${_conditionLabel(facility.condition)}'),
            if (facility.description?.isNotEmpty == true)
              Text(facility.description!),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(facility.isActive ? 'Aktif' : 'Nonaktif'),
                  backgroundColor: facility.isActive
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.grey.withValues(alpha: 0.15),
                  side: BorderSide.none,
                ),
              ],
            ),
          ],
        ),
        isThreeLine: false,
        trailing: canManage
            ? PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _openFacilityEdit(context, ref, facility);
                  } else if (value == 'status') {
                    _updateFacilityStatus(context, ref, facility);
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
                        facility.isActive
                            ? Icons.block
                            : Icons.check_circle_outline,
                      ),
                      title: Text(
                        facility.isActive ? 'Nonaktifkan' : 'Aktifkan',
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

  void _openFacilityEdit(
    BuildContext context,
    WidgetRef ref,
    OrganizationFacility facility,
  ) {
    final categories =
        ref.read(facilityCategoryListProvider(organizationId)).valueOrNull ??
        <FacilityCategory>[];
    final locations =
        ref
            .read(organizationLocationListProvider(organizationId))
            .valueOrNull ??
        <OrganizationLocation>[];

    _showFacilityForm(
      context,
      ref,
      facility: facility,
      categories: categories,
      locations: locations,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryState = ref.watch(
      facilityCategoryListProvider(organizationId),
    );
    final facilityState = ref.watch(
      organizationFacilityListProvider(organizationId),
    );
    final locationState = ref.watch(
      organizationLocationListProvider(organizationId),
    );
    final organizationState = ref.watch(
      organizationDetailProvider(organizationId),
    );

    final canManage = organizationState.valueOrNull?.role == 'administrator';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Fasilitas Organisasi'),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: () => _refresh(ref),
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.category_outlined), text: 'Kategori'),
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Fasilitas'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            categoryState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _errorView(
                context,
                _errorMessage(error),
                () => ref.invalidate(
                  facilityCategoryListProvider(organizationId),
                ),
              ),
              data: (categories) {
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(
                      facilityCategoryListProvider(organizationId),
                    );
                    await ref.read(
                      facilityCategoryListProvider(organizationId).future,
                    );
                  },
                  child: categories.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 140),
                            Icon(
                              Icons.category_outlined,
                              size: 56,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Center(
                              child: Text('Belum ada kategori fasilitas.'),
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: categories
                              .map(
                                (category) => _categoryTile(
                                  context,
                                  ref,
                                  category,
                                  canManage,
                                ),
                              )
                              .toList(),
                        ),
                );
              },
            ),
            facilityState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _errorView(
                context,
                _errorMessage(error),
                () => ref.invalidate(
                  organizationFacilityListProvider(organizationId),
                ),
              ),
              data: (facilities) {
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(
                      organizationFacilityListProvider(organizationId),
                    );
                    await ref.read(
                      organizationFacilityListProvider(organizationId).future,
                    );
                  },
                  child: facilities.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 140),
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 56,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Center(child: Text('Belum ada fasilitas.')),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: facilities
                              .map(
                                (facility) => _facilityTile(
                                  context,
                                  ref,
                                  facility,
                                  canManage,
                                ),
                              )
                              .toList(),
                        ),
                );
              },
            ),
          ],
        ),
        floatingActionButton: canManage
            ? Builder(
                builder: (context) {
                  final tabController = DefaultTabController.of(context);

                  return FloatingActionButton.extended(
                    onPressed: () {
                      if (tabController.index == 0) {
                        _showCategoryForm(context, ref);
                      } else {
                        final categories =
                            categoryState.valueOrNull ?? <FacilityCategory>[];
                        final locations =
                            locationState.valueOrNull ??
                            <OrganizationLocation>[];

                        _showFacilityForm(
                          context,
                          ref,
                          categories: categories,
                          locations: locations,
                        );
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah'),
                  );
                },
              )
            : null,
      ),
    );
  }

  Widget _errorView(
    BuildContext context,
    String message,
    VoidCallback onRetry,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
