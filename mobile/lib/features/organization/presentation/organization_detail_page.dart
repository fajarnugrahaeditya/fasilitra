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

  IconData _organizationIcon(String type) {
    switch (type) {
      case 'company':
        return Icons.business_rounded;
      case 'campus':
        return Icons.school_rounded;
      case 'community':
        return Icons.groups_rounded;
      default:
        return Icons.apartment_rounded;
    }
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _informationItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: Colors.white70),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navigationItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    hoverColor: colorScheme.primary.withValues(alpha: 0.12),
    splashColor: colorScheme.primary.withValues(alpha: 0.18),
    highlightColor: colorScheme.primary.withValues(alpha: 0.08),
    child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: highlighted
                      ? colorScheme.primary.withValues(alpha: 0.15)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: highlighted
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  size: 21,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final organizationState = ref.watch(
      organizationDetailProvider(organizationId),
    );

    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Organisasi'),
        actions: [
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
                const Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: Colors.redAccent,
                ),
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
          final isAdministrator = organization.role == 'administrator';

          final description = organization.description;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header organisasi
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colorScheme.primary.withValues(alpha: 0.20),
                        colorScheme.surfaceContainerHighest,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _organizationIcon(organization.type),
                          size: 36,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        organization.name,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _typeLabel(organization.type),
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          _roleLabel(organization.role, organization.isOwner),
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Informasi organisasi
                _sectionTitle(
                  'Informasi Organisasi',
                  'Identitas dan detail organisasi',
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 5,
                    ),
                    child: Column(
                      children: [
                        _informationItem(
                          icon: Icons.business_outlined,
                          title: 'Nama Organisasi',
                          value: organization.name,
                        ),
                        const Divider(height: 1),
                        _informationItem(
                          icon: Icons.link_rounded,
                          title: 'Slug',
                          value: organization.slug,
                        ),
                        const Divider(height: 1),
                        _informationItem(
                          icon: Icons.category_outlined,
                          title: 'Jenis Organisasi',
                          value: _typeLabel(organization.type),
                        ),
                        if (description != null && description.isNotEmpty) ...[
                          const Divider(height: 1),
                          _informationItem(
                            icon: Icons.description_outlined,
                            title: 'Deskripsi',
                            value: description,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // Operasional
                _sectionTitle(
                  'Operasional',
                  'Kelola data dan aktivitas fasilitas organisasi',
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        _navigationItem(
                          context: context,
                          icon: Icons.location_on_outlined,
                          title: 'Lokasi',
                          subtitle: 'Kelola gedung, lantai, dan area',
                          onTap: () {
                            context.push(
                              '/organizations/$organizationId/locations',
                            );
                          },
                        ),
                        _navigationItem(
                          context: context,
                          icon: Icons.inventory_2_outlined,
                          title: 'Fasilitas',
                          subtitle: 'Kelola data dan kondisi fasilitas',
                          onTap: () {
                            context.push(
                              '/organizations/$organizationId/facilities',
                            );
                          },
                        ),
                        _navigationItem(
                          context: context,
                          icon: Icons.assignment_outlined,
                          title: 'Laporan Kerusakan',
                          subtitle: 'Pantau dan tangani laporan fasilitas',
                          onTap: () {
                            context.push(
                              '/organizations/$organizationId/reports',
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // Manajemen
                _sectionTitle(
                  'Manajemen Organisasi',
                  'Anggota dan pengaturan organisasi',
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        _navigationItem(
                          context: context,
                          icon: Icons.groups_outlined,
                          title: 'Anggota',
                          subtitle: 'Lihat anggota dan peran masing-masing',
                          onTap: () {
                            context.push(
                              '/organizations/$organizationId/members',
                            );
                          },
                        ),
                        if (isAdministrator) ...[
                          _navigationItem(
                            context: context,
                            icon: Icons.category_outlined,
                            title: 'Kategori Laporan',
                            subtitle: 'Atur kategori kerusakan fasilitas',
                            onTap: () {
                              context.push(
                                '/organizations/$organizationId/report-categories',
                              );
                            },
                          ),
                          _navigationItem(
                            context: context,
                            icon: Icons.mail_outline_rounded,
                            title: 'Undangan Anggota',
                            subtitle: 'Buat dan kelola undangan organisasi',
                            onTap: () {
                              context.push(
                                '/organizations/$organizationId/invitations',
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
