import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../data/models/auth_response.dart';

class AuthController extends StateNotifier<AsyncValue<AuthUser?>> {
  final AuthRepository _repository;

  AuthController(this._repository) : super(const AsyncLoading());

  Future<void> login({required String email, required String password}) async {
    state = const AsyncLoading();

    try {
      final response = await _repository.login(
        email: email,
        password: password,
      );

      state = AsyncData(response.user);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    state = const AsyncLoading();

    try {
      final response = await _repository.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );

      state = AsyncData(response.user);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<void> restoreSession() async {
    state = const AsyncLoading();

    try {
      final user = await _repository.getCurrentUser();
      state = AsyncData(user);
    } catch (_) {
      state = const AsyncData(null);
    }
  }

  Future<void> logout() async {
    state = const AsyncLoading();

    try {
      await _repository.logout();
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }
}
