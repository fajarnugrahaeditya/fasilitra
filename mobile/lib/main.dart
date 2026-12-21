import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      routerConfig: router,
    );
  }
}
