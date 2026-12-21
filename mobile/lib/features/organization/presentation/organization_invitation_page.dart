import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'organization_invitation_provider.dart';

class OrganizationInvitationPage extends ConsumerWidget {
  final int organizationId;

  const OrganizationInvitationPage({super.key, required this.organizationId});

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
    }
    return 'Terjadi kesalahan. Silakan coba kembali.';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'active':
        return 'Aktif';
      case 'expired':
        return 'Kedaluwarsa';
      case 'revoked':
        return 'Dicabut';
      case 'used':
        return 'Batas penggunaan tercapai';
      default:
        return status;
    }
  }

  Future<void> _createInvitation(BuildContext context, WidgetRef ref) async {
    final maxUsesController = TextEditingController(text: '1');
    String selectedRole = 'technician';
    DateTime expiresAt = DateTime.now().add(const Duration(days: 7));

    final invitation = await showDialog<dynamic>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Buat Undangan'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Role anggota',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'technician',
                          child: Text('Teknisi'),
                        ),
                        DropdownMenuItem(value: 'staff', child: Text('Staff')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => selectedRole = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: maxUsesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Maksimal penggunaan',
                        hintText: 'Contoh: 5',
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Berlaku sampai'),
                      subtitle: Text(
                        '${expiresAt.day}/${expiresAt.month}/${expiresAt.year}',
                      ),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final selected = await showDatePicker(
                          context: context,
                          initialDate: expiresAt,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );

                        if (selected != null) {
                          setDialogState(() {
                            expiresAt = DateTime(
                              selected.year,
                              selected.month,
                              selected.day,
                              23,
                              59,
                              59,
                            );
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () async {
                    final maxUses = int.tryParse(maxUsesController.text.trim());

                    if (maxUses == null || maxUses < 1 || maxUses > 1000) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Maksimal penggunaan harus 1 sampai 1000.',
                          ),
                        ),
                      );
                      return;
                    }

                    try {
                      final result = await ref
                          .read(organizationInvitationRepositoryProvider)
                          .createInvitation(
                            organizationId: organizationId,
                            role: selectedRole,
                            maxUses: maxUses,
                            expiresAt: expiresAt,
                          );

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, result);
                      }
                    } catch (error) {
                      if (!dialogContext.mounted) return;

                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text(_errorMessage(error))),
                      );
                    }
                  },
                  child: const Text('Buat'),
                ),
              ],
            );
          },
        );
      },
    );

    maxUsesController.dispose();

    if (invitation != null && context.mounted) {
      ref.invalidate(organizationInvitationListProvider(organizationId));

      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Undangan berhasil dibuat'),
            content: SelectableText(
              'Kode undangan:\n\n${invitation.code}\n\n'
              'Bagikan kode ini kepada calon anggota. '
              'Kode hanya ditampilkan saat undangan dibuat.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Selesai'),
              ),
            ],
          );
        },
      );
    }
  }

  // Mencabut undangan organisasi
  Future<void> _revokeInvitation(
    BuildContext context,
    WidgetRef ref,
    int invitationId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cabut Undangan?'),
          content: const Text(
            'Kode undangan ini tidak akan bisa digunakan lagi. '
            'Anggota yang sudah bergabung tidak akan dikeluarkan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Cabut Undangan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(organizationInvitationRepositoryProvider)
          .revokeInvitation(
            organizationId: organizationId,
            invitationId: invitationId,
          );

      if (!context.mounted) return;

      ref.invalidate(organizationInvitationListProvider(organizationId));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Undangan berhasil dicabut.')),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invitationState = ref.watch(
      organizationInvitationListProvider(organizationId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Undangan Organisasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(
                organizationInvitationListProvider(organizationId),
              );
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: invitationState.when(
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
                      organizationInvitationListProvider(organizationId),
                    );
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (invitations) {
          if (invitations.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada undangan untuk organisasi ini.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: invitations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final invitation = invitations[index];

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.mail_outline)),
                  title: Text(
                    invitation.role == 'technician' ? 'Teknisi' : 'Staff',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Digunakan: ${invitation.usedCount}/${invitation.maxUses}\n'
                    'Berlaku sampai: ${invitation.expiresAt}',
                  ),
                  isThreeLine: true,
                  trailing: invitation.status == 'active'
                      ? IconButton(
                          tooltip: 'Cabut undangan',
                          icon: const Icon(Icons.block, color: Colors.red),
                          onPressed: () =>
                              _revokeInvitation(context, ref, invitation.id),
                        )
                      : Chip(label: Text(_statusLabel(invitation.status))),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createInvitation(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Buat Undangan'),
      ),
    );
  }
}
