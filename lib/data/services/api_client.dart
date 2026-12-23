import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/app_logger.dart';

class ApiClient {
  late final Dio _dio;
  static final ApiClient _instance = ApiClient._internal();

  factory ApiClient() {
    return _instance;
  }

  ApiClient._internal() {
    final baseUrl =
        const String.fromEnvironment('FINTRACE_API_BASE_URL').isNotEmpty
        ? const String.fromEnvironment('FINTRACE_API_BASE_URL')
        : (dotenv.env['API_BASE_URL'] ?? AppConfig.apiBaseUrl);
    final timeout = int.tryParse(dotenv.env['API_TIMEOUT'] ?? '30') ?? 30;

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: Duration(seconds: timeout),
        receiveTimeout: Duration(seconds: timeout),
        contentType: 'application/json',
        headers: {'Accept': 'application/json'},
      ),
    );

    // Intercepteurs
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          AppLogger.debug('📤 REQUEST: ${options.method} ${options.path}');
          AppLogger.debug(
            '📦 Data: ${shouldRedactRequestBody(options.path) ? '[redacted]' : options.data}',
          );
          return handler.next(options);
        },
        onResponse: (response, handler) {
          AppLogger.info(
            '📥 RESPONSE: ${response.statusCode} ${response.requestOptions.path}',
          );
          return handler.next(response);
        },
        onError: (error, handler) {
          if (shouldRedactRequestBody(error.requestOptions.path)) {
            AppLogger.error(
              '❌ AI request failed (${error.response?.statusCode ?? 'network error'}).',
            );
          } else {
            AppLogger.error('❌ ERROR: ${error.message}', error);
          }
          return handler.next(error);
        },
      ),
    );
  }

  /// Build a request option carrying the current Firebase ID token.
  /// The token is never logged or persisted by this client.
  Future<Options> authenticatedOptions() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Une session Firebase est requise.');
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('La session Firebase ne fournit pas de token valide.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  @visibleForTesting
  static bool shouldRedactRequestBody(String path) => path.startsWith('/ai/');

  // GET
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  // POST
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  // PUT
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  // PATCH
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  // DELETE
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  void _handleError(DioException error) {
    if (shouldRedactRequestBody(error.requestOptions.path)) {
      AppLogger.error(
        'Échec de la requête IA (${error.response?.statusCode ?? 'réseau'}).',
      );
      return;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        AppLogger.error('Timeout de connexion');
        break;
      case DioExceptionType.receiveTimeout:
        AppLogger.error('Timeout de réception');
        break;
      case DioExceptionType.badResponse:
        AppLogger.error('Mauvaise réponse: ${error.response?.statusCode}');
        break;
      case DioExceptionType.cancel:
        AppLogger.warning('Requête annulée');
        break;
      default:
        AppLogger.error('Erreur réseau: ${error.message}');
    }
  }

  // Définir le token d'authentification
  void setAuthToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  // Supprimer le token d'authentification
  void removeAuthToken() {
    _dio.options.headers.remove('Authorization');
  }
}
