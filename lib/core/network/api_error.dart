import 'package:dio/dio.dart';

/// Extrai uma mensagem amigável de erros vindos do Dio / FastAPI.
String formatApiError(Object error, {String fallback = 'Ocorreu um erro inesperado.'}) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map<String, dynamic> && first['msg'] is String) {
          return first['msg'] as String;
        }
      }
    } else if (data is String && data.trim().isNotEmpty && data.length < 240) {
      return data.trim();
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Tempo limite excedido. Tente novamente em instantes.';
      case DioExceptionType.connectionError:
        return 'Não foi possível conectar ao servidor. Verifique sua conexão.';
      case DioExceptionType.cancel:
        return 'Requisição cancelada.';
      default:
        final status = error.response?.statusCode;
        if (status == 401) {
          return 'Sua sessão expirou. Faça login novamente.';
        }
        if (status == 404) {
          return 'Recurso não encontrado.';
        }
        if (status != null && status >= 500) {
          return 'Erro interno no servidor ($status). Tente novamente.';
        }
    }
  }
  return fallback;
}
