import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

const _accessTokenKey = 'access_token';
const _refreshTokenKey = 'refresh_token';
const _usernameKey = 'username';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}

class AuthService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Dio _dio = Dio();

  /// Login with username/password via Keycloak ROPC grant
  Future<void> login(String username, String password) async {
    try {
      final response = await _dio.post(
        AppConfig.instance.keycloakTokenUrl,
        data: {
          'grant_type': 'password',
          'client_id': AppConfig.instance.keycloakClientId,
          'username': username,
          'password': password,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );

      final data = response.data as Map<String, dynamic>;
      await _storage.write(key: _accessTokenKey, value: data['access_token'] as String);
      await _storage.write(key: _refreshTokenKey, value: data['refresh_token'] as String?);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data?.toString() ?? 'no body';
      final url = AppConfig.instance.keycloakTokenUrl;
      // ignore: avoid_print
      print('[AUTH] status=$status url=$url body=$body');
      if (status == 401 || status == 400) {
        throw AuthException('Identifiants incorrects ($status)');
      }
      throw AuthException('Réseau: ${e.message}');
    }
  }

  /// Refresh access token using stored refresh token
  Future<bool> refreshToken() async {
    final refreshToken = await _storage.read(key: _refreshTokenKey);
    if (refreshToken == null) return false;

    try {
      final response = await _dio.post(
        AppConfig.instance.keycloakTokenUrl,
        data: {
          'grant_type': 'refresh_token',
          'client_id': AppConfig.instance.keycloakClientId,
          'refresh_token': refreshToken,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final data = response.data as Map<String, dynamic>;
      await _storage.write(key: _accessTokenKey, value: data['access_token'] as String);
      await _storage.write(key: _refreshTokenKey, value: data['refresh_token'] as String?);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> getAccessToken() => _storage.read(key: _accessTokenKey);

  Future<void> saveUsername(String username) => _storage.write(key: _usernameKey, value: username);

  Future<String?> getUsername() => _storage.read(key: _usernameKey);

  Future<void> logout() => _storage.deleteAll();

  Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
