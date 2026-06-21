import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'token_storage.dart';
import 'api_endpoints.dart';

/// Singleton Dio instance với auth interceptor.
class ApiClient {
  static final ApiClient _instance = ApiClient._();
  factory ApiClient() => _instance;
  ApiClient._() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiEndpoints.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ));
    _dio.interceptors.add(_AuthInterceptor(_tokenStorage));
  }

  late final Dio _dio;
  final _tokenStorage = TokenStorage();

  Dio get dio => _dio;

  /// Callback để navigate đến login khi token hết hạn.
  /// Widget tree phải set này trước khi dùng API.
  static GlobalKey<NavigatorState>? navigatorKey;
}

class _AuthInterceptor extends Interceptor {
  final TokenStorage _tokenStorage;
  _AuthInterceptor(this._tokenStorage);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      // Token hết hạn hoặc không hợp lệ → xóa token, về login
      _tokenStorage.deleteToken();
      final navKey = ApiClient.navigatorKey;
      if (navKey?.currentState != null) {
        navKey!.currentState!.pushNamedAndRemoveUntil('/login', (_) => false);
      }
    }
    handler.next(err);
  }
}
