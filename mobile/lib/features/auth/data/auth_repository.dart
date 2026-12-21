import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import 'models/auth_response.dart';

class AuthRepository {
  final Dio _dio = ApiClient.dio;

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      '/login',
      data: {'email': email, 'password': password},
    );

    final result = AuthResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );

    await TokenStorage.saveToken(result.token);

    return result;
  }

  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _dio.post(
      '/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    final result = AuthResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );

    await TokenStorage.saveToken(result.token);

    return result;
  }

  Future<AuthUser> getCurrentUser() async {
    final response = await _dio.get('/user');

    final data = Map<String, dynamic>.from(response.data as Map);

    return AuthUser.fromJson(Map<String, dynamic>.from(data['data'] as Map));
  }

  Future<void> logout() async {
    try {
      await _dio.post('/logout');
    } finally {
      await TokenStorage.deleteToken();
    }
  }
}
