import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/organization_member.dart';
import 'organization_member_provider.dart';
import 'organization_provider.dart';

class OrganizationMemberPage extends ConsumerWidget {
  final int organizationId;

  const OrganizationMemberPage({super.key, required this.organizationId});

  String _roleLabel(String role) {
    switch (role) {
      case 'administrator':
        return 'Administrator';
      case 'technician':
        return 'Teknisi';
      case 'staff':
        return 'Staff';
      default:
        return role;
    }
  }

  Future<void> _updateRole(
    BuildContext context,
    WidgetRef ref,
    OrganizationMember member,
    String role,
  ) async {
    try {
      await ref
          .read(organizationMemberRepositoryProvider)
          .updateMemberRole(
            organizationId: organizationId,
            memberId: member.id,
            role: role,
          );

      ref.invalidate(organizationMemberListProvider(organizationId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Role anggota berhasil diperbarui.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui role: $error')),
        );
      }
    }
  }

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    OrganizationMember member,
  ) async {
    final activating = member.status == 'inactive';
    final newStatus = activating ? 'active' : 'inactive';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            activating ? 'Aktifkan Anggota?' : 'Nonaktifkan Anggota?',
          ),
          content: Text(
            activating
                ? 'Anggota ${member.name} akan diaktifkan kembali.'
                : 'Anggota ${member.name} tidak lagi memiliki akses aktif ke organisasi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(activating ? 'Aktifkan' : 'Nonaktifkan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(organizationMemberRepositoryProvider)
          .updateMemberStatus(
            organizationId: organizationId,
            memberId: member.id,
            status: newStatus,
          );

      ref.invalidate(organizationMemberListProvider(organizationId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              activating
                  ? 'Anggota berhasil diaktifkan.'
                  : 'Anggota berhasil dinonaktifkan.',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui status: $error')),
        );
      }
    }
  }

  Widget _memberCard(
    BuildContext context,
    WidgetRef ref,
    OrganizationMember member,
    bool isAdministrator,
  ) {
    final isActive = member.status == 'active';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              child: Text(
                member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    member.email,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Chip(
                        label: Text(
                          member.isOwner ? 'Pemilik' : _roleLabel(member.role),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        label: Text(isActive ? 'Aktif' : 'Nonaktif'),
                        backgroundColor: isActive
                            ? Colors.green.withValues(alpha: 0.12)
                            : Colors.grey.withValues(alpha: 0.15),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isAdministrator && !member.isOwner)
              PopupMenuButton<String>(
                tooltip: 'Kelola anggota',
                onSelected: (value) {
                  if (value == 'technician' || value == 'staff') {
                    if (value != member.role) {
                      _updateRole(context, ref, member, value);
                    }
                  } else if (value == 'toggle_status') {
                    _updateStatus(context, ref, member);
                  }
                },
                itemBuilder: (context) => [
                  if (member.role != 'technician')
                    const PopupMenuItem(
                      value: 'technician',
                      child: Text('Ubah menjadi Teknisi'),
                    ),
                  if (member.role != 'staff')
                    const PopupMenuItem(
                      value: 'staff',
                      child: Text('Ubah menjadi Staff'),
                    ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'toggle_status',
                    child: Text(
                      isActive ? 'Nonaktifkan anggota' : 'Aktifkan anggota',
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersState = ref.watch(
      organizationMemberListProvider(organizationId),
    );

    final organizationState = ref.watch(
      organizationDetailProvider(organizationId),
    );

    final isAdministrator =
        organizationState.valueOrNull?.role == 'administrator';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anggota Organisasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(organizationMemberListProvider(organizationId));
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: membersState.when(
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
                  'Daftar anggota gagal dimuat.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(
                      organizationMemberListProvider(organizationId),
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (members) {
          if (members.isEmpty) {
            return const Center(child: Text('Belum ada anggota organisasi.'));
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(organizationMemberListProvider(organizationId));
              await ref.read(
                organizationMemberListProvider(organizationId).future,
              );
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '${members.length} anggota',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                ...members.map(
                  (member) =>
                      _memberCard(context, ref, member, isAdministrator),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
