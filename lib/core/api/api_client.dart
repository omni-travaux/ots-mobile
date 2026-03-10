import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/app_config.dart';

typedef UnauthorizedCallback = void Function();

class ApiClient {
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final UnauthorizedCallback? onUnauthorized;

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
          // Try to refresh
          final refreshToken = await _storage.read(key: 'refresh_token');
          if (refreshToken != null) {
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
              // Retry original request
              final opts = error.requestOptions;
              opts.headers['Authorization'] = 'Bearer $newToken';
              final retryResp = await _dio.fetch(opts);
              handler.resolve(retryResp);
              return;
            } catch (_) {
              // Refresh failed
            }
          }
          // Cannot recover — force logout
          await _storage.deleteAll();
          onUnauthorized?.call();
        }
        handler.next(error);
      },
    ));
  }

  Future<Response> get(String path, {Map<String, dynamic>? params}) =>
      _dio.get(path, queryParameters: params);

  Future<Response> post(String path, {dynamic data}) =>
      _dio.post(path, data: data);

  Future<Response> put(String path, {dynamic data}) =>
      _dio.put(path, data: data);

  Future<Response> patch(String path, {dynamic data}) => _dio.patch(path, data: data);

  Future<Response> delete(String path) => _dio.delete(path);

  Future<Response> postMultipart(String path, FormData formData) =>
      _dio.post(path, data: formData);
}
