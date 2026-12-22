import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_provider.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).logout();

      if (!context.mounted) return;

      context.go('/login');
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logout gagal. Silakan coba kembali.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fasilitra'),
        actions: [
          IconButton(
            onPressed: authState.isLoading ? null : () => _logout(context, ref),
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: authState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Halo,\n${user?.name ?? 'Pengguna'}',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _action(context, Icons.apartment, 'Organisasi', '/organizations', true),
                    _action(context, Icons.add, 'Buat', '/organizations/create', false),
                    _action(context, Icons.login, 'Gabung', '/organizations/join', false),
                  ],
                ),
                const SizedBox(height: 32),
                Card(
                  color: Colors.white,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(20),
                    textColor: AppColors.bottom,
                    iconColor: AppColors.bottom,
                    title: const Text('Organisasi Saya'),
                    subtitle: const Text('Lihat organisasi dan laporannya.'),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: () => context.push('/organizations'),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _action(
    BuildContext context,
    IconData icon,
    String label,
    String path,
    bool primary,
  ) {
    return Column(
      children: [
        IconButton.filled(
          onPressed: () => context.push(path),
          tooltip: label,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            fixedSize: const Size(68, 68),
            backgroundColor: primary ? AppColors.mint : AppColors.card,
            foregroundColor: primary ? AppColors.bottom : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label),
      ],
    );
  }
}
