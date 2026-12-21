import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fasilitra/main.dart';

import 'package:fasilitra/features/auth/data/auth_repository.dart';
import 'package:fasilitra/features/auth/data/models/auth_response.dart';
import 'package:fasilitra/features/auth/presentation/auth_provider.dart';

class FakeAuthRepository extends AuthRepository {
  @override
  Future<AuthUser> getCurrentUser() async {
    throw Exception('Belum ada sesi login');
  }
}

void main() {
  testWidgets('Fasilitra menampilkan halaman login', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const FasilitraApp(),
      ),
    );

    // Beri kesempatan proses restore session selesai.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang di Fasilitra'), findsOneWidget);

    expect(find.text('Masuk'), findsOneWidget);
  });
}
