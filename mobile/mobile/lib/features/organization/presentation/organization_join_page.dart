import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'organization_invitation_provider.dart';
import 'organization_provider.dart';

class OrganizationJoinPage extends ConsumerStatefulWidget {
  const OrganizationJoinPage({super.key});

  @override
  ConsumerState<OrganizationJoinPage> createState() =>
      _OrganizationJoinPageState();
}

class _OrganizationJoinPageState extends ConsumerState<OrganizationJoinPage> {
  final _codeController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
    }
    return 'Gagal bergabung. Silakan coba kembali.';
  }

  Future<void> _joinOrganization() async {
    final code = _codeController.text.trim().toUpperCase();

    if (code.length != 16) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode undangan harus terdiri dari 16 karakter.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await ref
          .read(organizationInvitationRepositoryProvider)
          .joinOrganization(code);

      ref.invalidate(organizationDetailProvider(result.organizationId));

      await ref.read(organizationControllerProvider.notifier).load();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Berhasil bergabung ke ${result.organizationName}.'),
        ),
      );

      context.go('/organizations');
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gabung Organisasi')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.group_add_outlined,
                size: 72,
                color: Colors.blue,
              ),
              const SizedBox(height: 24),
              Text(
                'Masukkan Kode Undangan',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'Masukkan kode undangan 16 karakter yang diberikan '
                'oleh administrator organisasi.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _codeController,
                maxLength: 16,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Kode undangan',
                  hintText: 'Contoh: ABCD1234EFGH5678',
                  prefixIcon: Icon(Icons.key_outlined),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _joinOrganization,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: Text(
                  _isSubmitting ? 'Memproses...' : 'Gabung Organisasi',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
