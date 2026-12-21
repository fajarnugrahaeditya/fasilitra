import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/organization_location.dart';
import 'organization_location_provider.dart';
import 'organization_provider.dart';

class OrganizationLocationPage extends ConsumerWidget {
  final int organizationId;

  const OrganizationLocationPage({super.key, required this.organizationId});

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
    }

    return 'Terjadi kesalahan. Silakan coba kembali.';
  }

  Future<void> _showLocationForm(
    BuildContext context,
    WidgetRef ref, {
    OrganizationLocation? location,
    List<OrganizationLocation> locations = const [],
  }) async {
    final nameController = TextEditingController(text: location?.name ?? '');
    final descriptionController = TextEditingController(
      text: location?.description ?? '',
    );

    int? selectedParentId = location?.parentId;

    // Lokasi tidak boleh menjadi parent dirinya sendiri
    // maupun menggunakan turunannya sebagai parent.
    final excludedIds = <int>{};

    if (location != null) {
      excludedIds.add(location.id);

      void collectChildren(int parentId) {
        for (final item in locations.where(
          (element) => element.parentId == parentId,
        )) {
          if (excludedIds.add(item.id)) {
            collectChildren(item.id);
          }
        }
      }

      collectChildren(location.id);
    }

    final availableParents = locations
        .where((item) => item.isActive && !excludedIds.contains(item.id))
        .toList();

    if (selectedParentId != null &&
        !availableParents.any((item) => item.id == selectedParentId)) {
      selectedParentId = null;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(location == null ? 'Tambah Lokasi' : 'Edit Lokasi'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nama lokasi',
                        hintText: 'Contoh: Gedung A',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi',
                        hintText: 'Deskripsi lokasi (opsional)',
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int?>(
                      initialValue: selectedParentId,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi induk',
                        helperText: 'Kosongkan jika lokasi utama.',
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Tidak ada (lokasi utama)'),
                        ),
                        ...availableParents.map(
                          (item) => DropdownMenuItem<int?>(
                            value: item.id,
                            child: Text(item.name),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedParentId = value;
                        });
                      },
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nama lokasi wajib diisi.'),
                        ),
                      );
                      return;
                    }

                    try {
                      final repository = ref.read(
                        organizationLocationRepositoryProvider,
                      );

                      if (location == null) {
                        await repository.createLocation(
                          organizationId: organizationId,
                          name: name,
                          description: descriptionController.text.trim().isEmpty
                              ? null
                              : descriptionController.text.trim(),
                          parentId: selectedParentId,
                        );
                      } else {
                        await repository.updateLocation(
                          organizationId: organizationId,
                          locationId: location.id,
                          name: name,
                          description: descriptionController.text.trim().isEmpty
                              ? null
                              : descriptionController.text.trim(),
                          parentId: selectedParentId,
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

    nameController.dispose();
    descriptionController.dispose();

    if (result == true && context.mounted) {
      ref.invalidate(organizationLocationListProvider(organizationId));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            location == null
                ? 'Lokasi berhasil ditambahkan.'
                : 'Lokasi berhasil diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    OrganizationLocation location,
  ) async {
    final newStatus = location.isActive ? 'inactive' : 'active';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            location.isActive ? 'Nonaktifkan lokasi?' : 'Aktifkan lokasi?',
          ),
          content: Text(
            location.isActive
                ? 'Lokasi "${location.name}" akan dinonaktifkan. '
                      'Pastikan tidak ada lokasi turunan atau fasilitas aktif.'
                : 'Lokasi "${location.name}" akan diaktifkan kembali.',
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
          .read(organizationLocationRepositoryProvider)
          .updateLocationStatus(
            organizationId: organizationId,
            locationId: location.id,
            status: newStatus,
          );

      ref.invalidate(organizationLocationListProvider(organizationId));

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'active'
                ? 'Lokasi berhasil diaktifkan.'
                : 'Lokasi berhasil dinonaktifkan.',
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

  Widget _locationTile(
    BuildContext context,
    WidgetRef ref,
    OrganizationLocation location,
    List<OrganizationLocation> allLocations,
    bool canManage, {
    int depth = 0,
  }) {
    final children = allLocations
        .where((item) => item.parentId == location.id)
        .toList();

    return Column(
      children: [
        Card(
          margin: EdgeInsets.only(left: depth * 18.0, bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              child: Icon(
                depth == 0
                    ? Icons.business_outlined
                    : Icons.location_on_outlined,
              ),
            ),
            title: Text(
              location.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (location.description?.isNotEmpty == true)
                  Text(location.description!),
                const SizedBox(height: 4),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(location.isActive ? 'Aktif' : 'Nonaktif'),
                  backgroundColor: location.isActive
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.grey.withValues(alpha: 0.15),
                  side: BorderSide.none,
                ),
              ],
            ),
            isThreeLine: location.description?.isNotEmpty == true,
            trailing: canManage
                ? PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showLocationForm(
                          context,
                          ref,
                          location: location,
                          locations: allLocations,
                        );
                      } else if (value == 'status') {
                        _updateStatus(context, ref, location);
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
                            location.isActive
                                ? Icons.block
                                : Icons.check_circle_outline,
                          ),
                          title: Text(
                            location.isActive ? 'Nonaktifkan' : 'Aktifkan',
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  )
                : null,
          ),
        ),
        ...children.map(
          (child) => _locationTile(
            context,
            ref,
            child,
            allLocations,
            canManage,
            depth: depth + 1,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationState = ref.watch(
      organizationLocationListProvider(organizationId),
    );

    final organizationState = ref.watch(
      organizationDetailProvider(organizationId),
    );

    final canManage = organizationState.valueOrNull?.role == 'administrator';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lokasi Organisasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(organizationLocationListProvider(organizationId));
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: locationState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text(_errorMessage(error), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(
                      organizationLocationListProvider(organizationId),
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (locations) {
          final rootLocations = locations
              .where((item) => item.parentId == null)
              .toList();

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(organizationLocationListProvider(organizationId));
              await ref.read(
                organizationLocationListProvider(organizationId).future,
              );
            },
            child: locations.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 140),
                      Icon(
                        Icons.location_off_outlined,
                        size: 56,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Center(child: Text('Belum ada lokasi organisasi.')),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: rootLocations
                        .map(
                          (location) => _locationTile(
                            context,
                            ref,
                            location,
                            locations,
                            canManage,
                          ),
                        )
                        .toList(),
                  ),
          );
        },
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () {
                final locations =
                    locationState.valueOrNull ?? <OrganizationLocation>[];

                _showLocationForm(context, ref, locations: locations);
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Lokasi'),
            )
          : null,
    );
  }
}
