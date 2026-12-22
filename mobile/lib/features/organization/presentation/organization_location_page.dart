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
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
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

                      final description = descriptionController.text.trim();

                      if (location == null) {
                        await repository.createLocation(
                          organizationId: organizationId,
                          name: name,
                          description: description.isEmpty ? null : description,
                          parentId: selectedParentId,
                        );
                      } else {
                        await repository.updateLocation(
                          organizationId: organizationId,
                          locationId: location.id,
                          name: name,
                          description: description.isEmpty ? null : description,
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
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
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

  Widget _buildLocationTree(
    BuildContext context,
    WidgetRef ref,
    OrganizationLocation location,
    List<OrganizationLocation> allLocations,
    bool canManage,
  ) {
    final children = allLocations
        .where((item) => item.parentId == location.id)
        .toList();

    return _LocationTreeItem(
      location: location,
      canManage: canManage,
      onEdit: () {
        _showLocationForm(
          context,
          ref,
          location: location,
          locations: allLocations,
        );
      },
      onToggleStatus: () {
        _updateStatus(context, ref, location);
      },
      children: children
          .map(
            (child) => _buildLocationTree(
              context,
              ref,
              child,
              allLocations,
              canManage,
            ),
          )
          .toList(),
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

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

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
        error: (error, stackTrace) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 48, color: colors.error),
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
          );
        },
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
                    children: [
                      const SizedBox(height: 140),
                      Icon(
                        Icons.location_off_outlined,
                        size: 56,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      const Center(child: Text('Belum ada lokasi organisasi.')),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'Tambahkan lokasi untuk mulai mengelola fasilitas.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                    children: [
                      Text(
                        'Struktur Lokasi',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kelola lokasi utama dan bagian di dalamnya.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ...rootLocations.map(
                        (location) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildLocationTree(
                            context,
                            ref,
                            location,
                            locations,
                            canManage,
                          ),
                        ),
                      ),
                    ],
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

class _LocationTreeItem extends StatefulWidget {
  final OrganizationLocation location;
  final List<Widget> children;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;

  const _LocationTreeItem({
    required this.location,
    required this.children,
    required this.canManage,
    required this.onEdit,
    required this.onToggleStatus,
  });

  @override
  State<_LocationTreeItem> createState() => _LocationTreeItemState();
}

class _LocationTreeItemState extends State<_LocationTreeItem>
    with SingleTickerProviderStateMixin {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final hasChildren = widget.children.isNotEmpty;
    final isRoot = widget.location.parentId == null;

    final accent = colors.primary;

    return Container(
      decoration: BoxDecoration(
        color: isRoot ? colors.surfaceContainer : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(isRoot ? 22 : 16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.25),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: hasChildren
                  ? () {
                      setState(() {
                        _expanded = !_expanded;
                      });
                    }
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        isRoot
                            ? Icons.business_outlined
                            : Icons.location_on_outlined,
                        color: accent,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.location.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (widget.location.description?.isNotEmpty ==
                              true) ...[
                            const SizedBox(height: 3),
                            Text(
                              widget.location.description!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              _LocationStatus(
                                isActive: widget.location.isActive,
                              ),
                              if (hasChildren) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '${widget.children.length} bagian',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.canManage)
                      PopupMenuButton<String>(
                        tooltip: 'Opsi lokasi',
                        onSelected: (value) {
                          if (value == 'edit') {
                            widget.onEdit();
                          } else if (value == 'status') {
                            widget.onToggleStatus();
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 19),
                                SizedBox(width: 12),
                                Text('Edit lokasi'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'status',
                            child: Row(
                              children: [
                                Icon(
                                  widget.location.isActive
                                      ? Icons.block_outlined
                                      : Icons.check_circle_outline,
                                  size: 19,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  widget.location.isActive
                                      ? 'Nonaktifkan'
                                      : 'Aktifkan',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    if (hasChildren)
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: colors.onSurfaceVariant,
                          size: 25,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
  duration: const Duration(milliseconds: 250),
  curve: Curves.easeInOut,
  alignment: Alignment.topCenter,
  child: !_expanded || !hasChildren
      ? const SizedBox(width: double.infinity)
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 12, 14),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 2,
                  margin: const EdgeInsets.only(
                    left: 7,
                    right: 13,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      for (
                        int i = 0;
                        i < widget.children.length;
                        i++
                      ) ...[
                        if (i > 0) const SizedBox(height: 8),
                        widget.children[i],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
),
        ],
      ),
    );
  }
}

class _LocationStatus extends StatelessWidget {
  final bool isActive;

  const _LocationStatus({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final background = isActive
        ? colors.primary.withValues(alpha: 0.13)
        : colors.onSurface.withValues(alpha: 0.07);

    final foreground = isActive ? colors.primary : colors.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
