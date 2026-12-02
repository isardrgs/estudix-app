import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../env.dart';

/// Cliente HTTP Singleton (RNF10) baseado em Dio para comunicação com o FastAPI.
///
/// Anexa automaticamente o header `Authorization: Bearer <token>` da sessão
/// ativa do Supabase em todas as requisições e tenta renovar o token uma vez
/// em caso de resposta `401 Unauthorized`.
class ApiClient {
  ApiClient._internal()
      : _dio = Dio(
          BaseOptions(
            baseUrl: Env.apiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 60),
            sendTimeout: const Duration(seconds: 60),
            headers: const {'Accept': 'application/json'},
          ),
        ) {
    _dio.interceptors.add(_authInterceptor());
  }

  static final ApiClient instance = ApiClient._internal();

  factory ApiClient() => instance;

  final Dio _dio;

  Dio get dio => _dio;

  String? get _accessToken {
    if (!SupabaseConfig.isInitialized) return null;
    return Supabase.instance.client.auth.currentSession?.accessToken;
  }

  InterceptorsWrapper _authInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = _accessToken;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) async {
        final status = err.response?.statusCode;
        final alreadyRetried = err.requestOptions.extra['_retried'] == true;
        if (status == 401 &&
            !alreadyRetried &&
            SupabaseConfig.isInitialized &&
            Supabase.instance.client.auth.currentSession != null) {
          try {
            final refreshed =
                await Supabase.instance.client.auth.refreshSession();
            final newToken = refreshed.session?.accessToken;
            if (newToken != null && newToken.isNotEmpty) {
              final opts = err.requestOptions;
              opts.headers['Authorization'] = 'Bearer $newToken';
              opts.extra['_retried'] = true;
              final retryResponse = await _dio.fetch<dynamic>(opts);
              return handler.resolve(retryResponse);
            }
          } catch (_) {
            // Falha ao renovar sessão: propaga o erro 401 original.
          }
        }
        handler.next(err);
      },
    );
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
}
