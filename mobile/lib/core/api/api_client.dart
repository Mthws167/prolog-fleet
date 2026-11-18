import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// URL base da API. Na Web o app é servido pelo nginx na mesma origem da API (`/api/v1`).
/// No Android, o emulador enxerga a máquina em 10.0.2.2; em aparelho ou outro ambiente use
/// `--dart-define=API_BASE_URL=https://.../api/v1`.
String defaultBaseUrl() {
  const fromEnv = String.fromEnvironment('API_BASE_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  if (kIsWeb) return '/api/v1';
  if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8080/api/v1';
  return 'http://localhost:8080/api/v1';
}

/// Erro da API no formato RFC 7807, normalizado para as telas (equivale ao ApiError do client React).
class ApiError implements Exception {
  ApiError(this.status, this.message, {this.code, Map<String, String>? fieldErrors}) : fieldErrors = fieldErrors ?? const {};

  factory ApiError.from(Object error) {
    if (error is ApiError) return error;
    if (error is DioException) {
      final response = error.response;
      if (response == null) {
        return ApiError(0, 'Não foi possível conectar ao servidor. Verifique sua conexão.');
      }
      final data = response.data;
      final status = response.statusCode ?? 0;
      if (data is Map<String, dynamic>) {
        final errors = <String, String>{
          for (final e in (data['errors'] as List<dynamic>? ?? const []))
            (e as Map<String, dynamic>)['field'] as String: e['message'] as String,
        };
        return ApiError(status, (data['detail'] as String?) ?? _defaultMessage(status), code: data['code'] as String?, fieldErrors: errors);
      }
      return ApiError(status, _defaultMessage(status));
    }
    return ApiError(0, 'Erro inesperado. Tente novamente.');
  }

  final int status;
  final String message;
  final String? code;
  final Map<String, String> fieldErrors;

  bool get isNotFound => status == 404;

  static String _defaultMessage(int status) {
    if (status == 401) return 'Sua sessão expirou. Entre novamente.';
    if (status == 403) return 'Você não tem permissão para esta ação.';
    if (status == 404) return 'Registro não encontrado.';
    if (status == 413) return 'Arquivo muito grande.';
    if (status == 429) return 'Muitas tentativas. Aguarde um instante.';
    if (status >= 500) return 'Erro no servidor. Tente novamente em instantes.';
    return 'Não foi possível concluir a operação.';
  }

  @override
  String toString() => message;
}

/// Cria o cliente HTTP: envia o token em `Authorization` e avisa a sessão em qualquer 401 fora do login.
Dio createDio({required String baseUrl, required String? Function() token, required VoidCallback onUnauthorized, HttpClientAdapter? adapter}) {
  final dio = Dio(BaseOptions(baseUrl: baseUrl, connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 30)));
  if (adapter != null) dio.httpClientAdapter = adapter;
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final value = token();
        if (value != null) options.headers['Authorization'] = 'Bearer $value';
        handler.next(options);
      },
      onError: (error, handler) {
        final isLogin = error.requestOptions.path.endsWith('/auth/login');
        if (error.response?.statusCode == 401 && !isLogin) onUnauthorized();
        handler.next(error);
      },
    ),
  );
  return dio;
}
