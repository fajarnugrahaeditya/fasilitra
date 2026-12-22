import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_provider.dart';
import 'routes/app_router.dart';

void main() {
  runApp(const ProviderScope(child: FasilitraApp()));
}

class FasilitraApp extends ConsumerStatefulWidget {
  const FasilitraApp({super.key});

  @override
  ConsumerState<FasilitraApp> createState() => _FasilitraAppState();
}

class _FasilitraAppState extends ConsumerState<FasilitraApp> {
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(authControllerProvider.notifier).restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Fasilitra',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
    );
  }
}
