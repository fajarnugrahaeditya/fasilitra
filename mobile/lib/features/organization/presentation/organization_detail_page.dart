import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'organization_provider.dart';

class OrganizationDetailPage extends ConsumerWidget {
  final int organizationId;

  const OrganizationDetailPage({super.key, required this.organizationId});

  String _typeLabel(String type) {
    switch (type) {
      case 'company':
        return 'Perusahaan';
      case 'community':
        return 'Komunitas';
      case 'campus':
        return 'Kampus';
      default:
        return 'Lainnya';
    }
  }

  String _roleLabel(String role, bool isOwner) {
    if (isOwner) return 'Pemilik Organisasi';

    switch (role) {
      case 'administrator':
        return 'Administrator';
      case 'technician':
        return 'Teknisi';
      case 'staff':
        return 'Staff';
      default:
        return role.isEmpty ? '-' : role;
    }
  }

  Widget _informationTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Icon(icon)),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, color: Colors.grey),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final organizationState = ref.watch(
      organizationDetailProvider(organizationId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Organisasi'),
        actions: [
          if (organizationState.valueOrNull?.role == 'administrator')
            IconButton(
              tooltip: 'Kelola Undangan',
              onPressed: () {
                context.push('/organizations/$organizationId/invitations');
              },
              icon: const Icon(Icons.mail_outline),
            ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(organizationDetailProvider(organizationId));
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: organizationState.when(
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
                  'Detail organisasi gagal dimuat.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(organizationDetailProvider(organizationId));
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (organization) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                CircleAvatar(
                  radius: 42,
                  child: Icon(
                    organization.type == 'company'
                        ? Icons.business
                        : organization.type == 'campus'
                        ? Icons.school
                        : Icons.groups,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  organization.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  _typeLabel(organization.type),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 28),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Informasi Organisasi',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _informationTile(
                          icon: Icons.business_outlined,
                          title: 'Nama Organisasi',
                          value: organization.name,
                        ),
                        const Divider(),
                        _informationTile(
                          icon: Icons.link,
                          title: 'Slug',
                          value: organization.slug,
                        ),
                        const Divider(),
                        _informationTile(
                          icon: Icons.category_outlined,
                          title: 'Jenis Organisasi',
                          value: _typeLabel(organization.type),
                        ),
                        const Divider(),
                        _informationTile(
                          icon: Icons.admin_panel_settings_outlined,
                          title: 'Peran Anda',
                          value: _roleLabel(
                            organization.role,
                            organization.isOwner,
                          ),
                        ),
                        if (organization.description != null &&
                            organization.description!.isNotEmpty) ...[
                          const Divider(),
                          _informationTile(
                            icon: Icons.description_outlined,
                            title: 'Deskripsi',
                            value: organization.description!,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    context.push('/organizations/$organizationId/locations');
                  },
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('Lihat Lokasi Organisasi'),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () {
                    context.push('/organizations/$organizationId/facilities');
                  },
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Lihat Fasilitas Organisasi'),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    context.push('/organizations/$organizationId/reports');
                  },
                  icon: const Icon(Icons.assignment_outlined),
                  label: const Text('Laporan Kerusakan'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    context.push('/organizations/$organizationId/members');
                  },
                  icon: const Icon(Icons.groups_outlined),
                  label: const Text('Lihat Anggota Organisasi'),
                ),
                if (organization.role == 'administrator') ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      context.push(
                        '/organizations/$organizationId/report-categories',
                      );
                    },
                    icon: const Icon(Icons.category_outlined),
                    label: const Text('Kelola Kategori Laporan'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      context.push(
                        '/organizations/$organizationId/invitations',
                      );
                    },
                    icon: const Icon(Icons.mail_outline),
                    label: const Text('Kelola Undangan Anggota'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
