import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

typedef UnauthorizedCallback = void Function();

/// Converts a raw Dio/network error to a human-readable French message.
String humanizeError(Object err) {
  if (err is ApiException) return err.message;
  if (err is DioException) {
    final status = err.response?.statusCode;
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      return 'Le serveur met trop de temps à répondre. Réessayez.';
    }
    if (err.type == DioExceptionType.connectionError) {
      return 'Impossible de joindre le serveur. Vérifiez votre connexion.';
    }
    if (status == null) return 'Erreur réseau. Vérifiez votre connexion.';
    return switch (status) {
      400 => 'Données invalides. Vérifiez les champs du formulaire.',
      401 => 'Session expirée. Veuillez vous reconnecter.',
      403 => 'Vous n\'avez pas les droits pour effectuer cette action.',
      404 => 'Ressource introuvable.',
      409 => 'Conflit : cette ressource existe déjà.',
      422 => 'Données incorrectes envoyées au serveur.',
      500 => 'Erreur interne du serveur. Réessayez dans quelques instants.',
      502 || 503 || 504 => 'Serveur temporairement indisponible. Réessayez plus tard.',
      _ => 'Erreur serveur ($status).',
    };
  }
  if (err is ApiException) return err.message;
  return 'Une erreur inattendue s\'est produite.';
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class ApiClient {
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final UnauthorizedCallback? onUnauthorized;

  // Prevents concurrent refresh attempts (race condition guard)
  Future<String?>? _refreshFuture;

  ApiClient({this.onUnauthorized}) {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.instance.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'access_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          final newToken = await _refreshAccessToken();
          if (newToken != null) {
            // Retry original request with the fresh token
            final opts = error.requestOptions;
            opts.headers['Authorization'] = 'Bearer $newToken';
            try {
              final retryResp = await _dio.fetch(opts);
              handler.resolve(retryResp);
              return;
            } catch (retryErr) {
              handler.next(error);
              return;
            }
          }
          // Refresh failed — force logout
          await _storage.deleteAll();
          onUnauthorized?.call();
        }
        // Convert to ApiException with friendly message
        handler.reject(
          DioException(
            requestOptions: error.requestOptions,
            response: error.response,
            type: error.type,
            error: ApiException(humanizeError(error), statusCode: error.response?.statusCode),
          ),
        );
      },
    ));
  }

  /// Ensures only one refresh call runs at a time.
  /// All concurrent 401s wait on the same future.
  Future<String?> _refreshAccessToken() {
    _refreshFuture ??= _doRefresh().whenComplete(() => _refreshFuture = null);
    return _refreshFuture!;
  }

  Future<String?> _doRefresh() async {
    final refreshToken = await _storage.read(key: 'refresh_token');
    if (refreshToken == null) return null;
    try {
      final refreshDio = Dio();
      final resp = await refreshDio.post(
        AppConfig.instance.keycloakTokenUrl,
        data: {
          'grant_type': 'refresh_token',
          'client_id': AppConfig.instance.keycloakClientId,
          'refresh_token': refreshToken,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final newToken = resp.data['access_token'] as String;
      final newRefresh = resp.data['refresh_token'] as String?;
      await _storage.write(key: 'access_token', value: newToken);
      if (newRefresh != null) {
        await _storage.write(key: 'refresh_token', value: newRefresh);
      }
      return newToken;
    } catch (_) {
      return null;
    }
  }

  Future<Response> get(String path, {Map<String, dynamic>? params}) =>
      _wrap(() => _dio.get(path, queryParameters: params));

  Future<Response> post(String path, {dynamic data}) =>
      _wrap(() => _dio.post(path, data: data));

  Future<Response> put(String path, {dynamic data}) =>
      _wrap(() => _dio.put(path, data: data));

  Future<Response> patch(String path, {dynamic data}) =>
      _wrap(() => _dio.patch(path, data: data));

  Future<Response> delete(String path) =>
      _wrap(() => _dio.delete(path));

  Future<Response> postMultipart(String path, FormData formData) =>
      _wrap(() => _dio.post(path, data: formData));

  Future<Response> _wrap(Future<Response> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      // If the interceptor already wrapped the error, rethrow the ApiException
      final inner = e.error;
      if (inner is ApiException) throw inner;
      throw ApiException(humanizeError(e), statusCode: e.response?.statusCode);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(humanizeError(e));
    }
  }
}
