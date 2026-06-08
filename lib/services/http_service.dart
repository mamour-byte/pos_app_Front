import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_config.dart';
import '../core/network/auth_interceptor.dart';
import '../core/security/token_manager.dart';
import 'auth_storage.dart';

class HttpServiceException implements Exception {
  final String message;
  final int? statusCode;

  const HttpServiceException(this.message, {this.statusCode});

  @override
  String toString() =>
      'HttpServiceException(statusCode: $statusCode, message: $message)';
}

class HttpService {
  static const String _cachePrefix = 'cache_';
  static final HttpService _instance = HttpService._internal();

  factory HttpService() => _instance;

  HttpService._internal();

  late final Dio _dio;
  bool _isInitialized = false;

  void Function()? _onSessionExpired;

  /// Enregistre le callback de session expirée (appelé par main.dart)
  void setSessionExpiredCallback(void Function() callback) {
    _onSessionExpired = callback;
    // Si déjà initialisé, mettre à jour l'interceptor
    if (_isInitialized) {
      _dio.interceptors.removeWhere((i) => i is AuthInterceptor);
      _dio.interceptors.add(
        AuthInterceptor(_dio, onSessionExpired: _onSessionExpired),
      );
    }
  }

  void init() {
    if (_isInitialized) return;

    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        sendTimeout: ApiConfig.sendTimeout,
        responseType: ResponseType.json,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      AuthInterceptor(_dio, onSessionExpired: _onSessionExpired),
    );

    // Retry 429 avec backoff exponentiel
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) async {
          final path = error.requestOptions.path;
          
          // STRICT : Ne jamais retry les routes d'auth ou d'OTP
          if (path.contains('/auth/phone') || 
              path.contains('/otp/') || 
              path.contains('/login')) {
            return handler.next(error);
          }

          if (error.response?.statusCode == 429) {
            final retryCount =
                error.requestOptions.extra['retryCount'] as int? ?? 0;
            if (retryCount < ApiConfig.maxRetryAttempts) {
              try {
                await Future.delayed(Duration(seconds: 1 << retryCount));
                error.requestOptions.extra['retryCount'] = retryCount + 1;
                final retried = await _dio.fetch(error.requestOptions);
                return handler.resolve(retried);
              } on DioException catch (retryError) {
                return handler.next(retryError);
              } catch (e) {
                return handler.next(error);
              }
            }
          }
          return handler.next(error);
        },
      ),
    );

    _isInitialized = true;
  }

  Dio get dio {
    if (!_isInitialized) {
      init();
    }
    return _dio;
  }

  static bool isSuccessStatus(int? statusCode) {
    return statusCode != null && statusCode >= 200 && statusCode < 300;
  }

  static String extractErrorMessage(
    dynamic data, {
    String fallback = ApiConfig.errUnknown,
  }) {
    if (data is Map<String, dynamic>) {
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }

      final error = data['error'];
      if (error is String && error.trim().isNotEmpty) {
        return error.trim();
      }

      if (error is List && error.isNotEmpty) {
        return error.first.toString();
      }

      if (error is Map && error.isNotEmpty) {
        final firstValue = error.values.first;
        if (firstValue is List && firstValue.isNotEmpty) {
          return firstValue.first.toString();
        }
        if (firstValue != null) {
          return firstValue.toString();
        }
      }
    }

    if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }

    return fallback;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _send(
      () => _dio.get(path, queryParameters: queryParameters, options: options),
    );
  }

  Future<Response<dynamic>> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _send(
      () => _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<dynamic>> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _send(
      () => _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<dynamic>> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _send(
      () => _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<dynamic>> getWithCache(
    String path, {
    Duration cacheDuration = const Duration(hours: 1),
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = await _buildCacheKey(
      path,
      queryParameters: queryParameters,
    );
    final cachedData = prefs.getString(cacheKey);
    final cacheTime = prefs.getInt('${cacheKey}_time');

    if (cachedData != null &&
        cacheTime != null &&
        DateTime.now().millisecondsSinceEpoch - cacheTime <
            cacheDuration.inMilliseconds) {
      final parsed = _decodePayload(cachedData);
      if (parsed != null) {
        return Response<dynamic>(
          requestOptions: RequestOptions(path: path),
          data: parsed,
          statusCode: 200,
          extra: const {'fromCache': true},
        );
      }

      await prefs.remove(cacheKey);
      await prefs.remove('${cacheKey}_time');
    }

    final response = await get(
      path,
      queryParameters: queryParameters,
      options: options,
    );

    if (isSuccessStatus(response.statusCode) && response.data != null) {
      await prefs.setString(cacheKey, jsonEncode(response.data));
      await prefs.setInt(
        '${cacheKey}_time',
        DateTime.now().millisecondsSinceEpoch,
      );
    }

    return response;
  }

  static Future<void> invalidateGetCache(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final keysToRemove = prefs
        .getKeys()
        .where((key) => key.startsWith(_cachePrefix) && key.contains('_$path'))
        .toList();

    for (final key in keysToRemove) {
      await prefs.remove(key);
      await prefs.remove('${key}_time');
    }
  }

  Future<Response<dynamic>> _send(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      final response = await request();
      return response;
    } on DioException catch (error) {
      // Si on a une réponse du serveur (ex: 429, 401, 500)
      if (error.response != null) {
        return error.response!;
      }

      // Erreur de connexion (Timeout, pas d'internet, etc.)
      throw HttpServiceException(
        _mapNetworkError(error),
        statusCode: null,
      );
    } catch (e) {
      throw HttpServiceException(
        'Une erreur inattendue est survenue',
        statusCode: null,
      );
    }
  }

  dynamic _decodePayload(dynamic rawData) {
    return rawData;
  }

  String _mapNetworkError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Le serveur met trop de temps à répondre.';
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        return 'Erreur réseau. Vérifiez votre connexion internet.';
      case DioExceptionType.cancel:
        return 'Requête annulée.';
      case DioExceptionType.badCertificate:
        return 'Certificat serveur invalide.';
      case DioExceptionType.badResponse:
        return extractErrorMessage(error.response?.data);
    }
  }

  Future<String> _buildCacheKey(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final scope = await _getCacheScope();
    final normalizedQuery = _normalizeQuery(queryParameters);
    return '$_cachePrefix${scope}_$path$normalizedQuery';
  }

  Future<String> _getCacheScope() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('UserId');
    if (userId != null && userId.isNotEmpty) {
      return 'user_$userId';
    }

    final token = await TokenManager.getAccessToken();
    if (token != null && token.isNotEmpty) {
      return 'token_${_stableHash(token)}';
    }

    return 'guest';
  }

  String _normalizeQuery(Map<String, dynamic>? queryParameters) {
    if (queryParameters == null || queryParameters.isEmpty) {
      return '';
    }

    final entries = queryParameters.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final query = entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join('&');
    return '?$query';
  }

  String _stableHash(String input) {
    var hash = 2166136261;
    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash.toRadixString(16);
  }
}
