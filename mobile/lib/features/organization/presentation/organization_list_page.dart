import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'organization_provider.dart';

class OrganizationListPage extends ConsumerStatefulWidget {
  const OrganizationListPage({super.key});

  @override
  ConsumerState<OrganizationListPage> createState() =>
      _OrganizationListPageState();
}

class _OrganizationListPageState extends ConsumerState<OrganizationListPage> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(organizationControllerProvider.notifier).load();
    });
  }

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
    if (isOwner) return 'Pemilik';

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

  @override
  Widget build(BuildContext context) {
    final organizationState = ref.watch(organizationControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organisasi Saya'),
        actions: [
          IconButton(
            tooltip: 'Gabung Organisasi',
            onPressed: () {
              context.push('/organizations/join');
            },
            icon: const Icon(Icons.group_add_outlined),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.read(organizationControllerProvider.notifier).load();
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
                  'Gagal memuat organisasi.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.read(organizationControllerProvider.notifier).load();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (organizations) {
          if (organizations.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.apartment_outlined,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Belum ada organisasi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Buat organisasi baru atau bergabung '
                      'menggunakan kode undangan.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () {
                        context.push('/organizations/create');
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Buat Organisasi'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        context.push('/organizations/join');
                      },
                      icon: const Icon(Icons.group_add_outlined),
                      label: const Text('Gabung Organisasi'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: organizations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final organization = organizations[index];

              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    child: Icon(
                      organization.type == 'company'
                          ? Icons.business
                          : organization.type == 'campus'
                          ? Icons.school
                          : Icons.groups,
                    ),
                  ),
                  title: Text(
                    organization.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_typeLabel(organization.type)),
                        Text(
                          _roleLabel(organization.role, organization.isOwner),
                        ),
                        if (organization.description != null &&
                            organization.description!.isNotEmpty)
                          Text(organization.description!),
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    context.push('/organizations/${organization.id}');
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/organizations/create');
        },
        icon: const Icon(Icons.add),
        label: const Text('Buat Organisasi'),
      ),
    );
  }
}
