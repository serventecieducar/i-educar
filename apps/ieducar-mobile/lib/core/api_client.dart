import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session_store.dart';

class ApiClient {
  ApiClient(this._ref) {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final session = _ref.read(sessionProvider);
        final base = session.baseUrl;
        if (base != null && base.isNotEmpty) {
          options.baseUrl = '$base/api/apps/v1';
        }
        final token = session.token;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          await _ref.read(sessionProvider.notifier).clearSession();
        }
        handler.next(error);
      },
    ));
  }

  final Ref _ref;
  late final Dio _dio;

  Dio get dio => _dio;

  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query}) {
    return _dio.get(path, queryParameters: query);
  }

  Future<Response<dynamic>> post(String path, {Object? data}) {
    return _dio.post(path, data: data);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref));
