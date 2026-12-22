import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/auth_provider.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/register_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/organization/presentation/organization_create_page.dart';
import '../features/organization/presentation/organization_detail_page.dart';
import '../features/organization/presentation/organization_facility_page.dart';
import '../features/organization/presentation/organization_invitation_page.dart';
import '../features/organization/presentation/organization_join_page.dart';
import '../features/organization/presentation/organization_list_page.dart';
import '../features/organization/presentation/organization_location_page.dart';
import '../features/organization/presentation/organization_member_page.dart';
import '../features/reports/presentation/report_create_page.dart';
import '../features/reports/presentation/report_list_page.dart';
import '../features/reports/presentation/report_category_page.dart';

class RouterRefreshNotifier extends ChangeNotifier {
  void refresh() {
    notifyListeners();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier();

  ref.listen(authControllerProvider, (previous, next) {
    refreshNotifier.refresh();
  });

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.isLoading) {
        return location == '/' ? null : '/';
      }

      final loggedIn = authState.valueOrNull != null;
      final isAuthPage = location == '/login' || location == '/register';

      if (!loggedIn) {
        if (isAuthPage) return null;
        return '/login';
      }

      if (isAuthPage || location == '/') {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        },
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardPage(),
      ),
      GoRoute(
        path: '/organizations',
        builder: (context, state) => const OrganizationListPage(),
      ),
      GoRoute(
        path: '/organizations/create',
        builder: (context, state) => const OrganizationCreatePage(),
      ),
      GoRoute(
        path: '/organizations/join',
        builder: (context, state) => const OrganizationJoinPage(),
      ),

      // Form pembuatan laporan
      GoRoute(
        path: '/organizations/:id/reports/create',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return ReportCreatePage(organizationId: id);
        },
      ),

      // Daftar laporan
      GoRoute(
        path: '/organizations/:id/reports',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return ReportListPage(organizationId: id);
        },
      ),
      // Manajemen kategori laporan
      GoRoute(
        path: '/organizations/:id/report-categories',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return ReportCategoryPage(organizationId: id);
        },
      ),
      GoRoute(
        path: '/organizations/:id/invitations',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return OrganizationInvitationPage(organizationId: id);
        },
      ),
      GoRoute(
        path: '/organizations/:id/members',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return OrganizationMemberPage(organizationId: id);
        },
      ),
      GoRoute(
        path: '/organizations/:id/locations',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return OrganizationLocationPage(organizationId: id);
        },
      ),
      GoRoute(
        path: '/organizations/:id/facilities',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return OrganizationFacilityPage(organizationId: id);
        },
      ),
      GoRoute(
        path: '/organizations/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);

          return OrganizationDetailPage(organizationId: id);
        },
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });

  return router;
});
