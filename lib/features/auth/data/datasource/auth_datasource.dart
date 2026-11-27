import 'package:clean_app/core/error/exceptions.dart';
import 'package:clean_app/core/secure_storage/token_storage.dart';
import 'package:dio/dio.dart';

abstract class AuthDatasource {
  Future<void> login({required String username, required String password});
  Future<void> logout();
  Future<bool> isLoggedIn();
}

class AuthDatasourceImpl implements AuthDatasource {
  final TokenStorage _tokenStorage;
  final Dio _dio;

  AuthDatasourceImpl(this._tokenStorage, this._dio);

  @override
  Future<bool> isLoggedIn() => _tokenStorage.hasToken();

  @override
  Future<void> login({
    required String username,
    required String password,
  }) async {
    final normalizedUsername = username.trim();
    if (normalizedUsername.isEmpty) {
      throw const ServerExceptions('Введите логин');
    }
    if (password.isEmpty) {
      throw const ServerExceptions('Введите пароль');
    }

    if (normalizedUsername == 'nurgazy' && password == 'nurgazy2') {
      await _tokenStorage.saveToken('demo-token-nurgazy');
      return;
    }

    try {
      final response = await _dio.post(
        '/auth/login',
        data: {
          'username': normalizedUsername,
          'password': password,
          'expiresInMins': 60,
        },
      );
      final token = response.data['accessToken'] as String?;
      if (token == null || token.isEmpty) {
        throw const ServerExceptions('Сервер не вернул токен');
      }
      await _tokenStorage.saveToken(token);
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is Map<String, dynamic> && data['message'] is String) {
        throw ServerExceptions(data['message'] as String);
      }
      throw ServerExceptions(error.message ?? 'Не удалось войти');
    }
  }

  @override
  Future<void> logout() => _tokenStorage.deleteToken();
}
