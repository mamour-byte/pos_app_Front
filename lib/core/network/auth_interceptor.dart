import 'dart:async';
import 'package:dio/dio.dart';
import '../security/token_manager.dart';
import '../security/device_service.dart';
import '../security/auth_storage.dart';

/// Interceptor Dio responsable de :
/// 1. Injecter le Bearer token sur chaque requête
/// 2. Tenter un refresh automatique sur 401
/// 3. Rejouer la requête originale après refresh
/// 4. Nettoyer la session si le refresh échoue
class AuthInterceptor extends Interceptor {
  final Dio _dio;

  /// Callback appelé quand la session est définitivement expirée
  /// (refresh échoué ou absent) — utilisé pour rediriger vers login
  final void Function()? onSessionExpired;

  // Verrou pour éviter plusieurs refresh simultanés
  bool _isRefreshing = false;
  final List<_PendingRequest> _pendingQueue = [];

  AuthInterceptor(this._dio, {this.onSessionExpired});

  // ── onRequest ───────────────────────────────────────────────────────────────

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    print('[DEBUG] AuthInterceptor.onRequest: path=${options.path}');
    // Routes publiques — pas de token nécessaire
    if (_isPublicRoute(options.path)) {
      print(
        '[DEBUG] AuthInterceptor.onRequest: Public route detected, skipping authorization header injection',
      );
      return handler.next(options);
    }

    final token = await TokenManager.getAccessToken();
    print(
      '[DEBUG] AuthInterceptor.onRequest: Fetched token (empty=${token == null || token.isEmpty})',
    );
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
      print(
        '[DEBUG] AuthInterceptor.onRequest: Added Authorization Bearer header',
      );
    }

    handler.next(options);
  }

  // ── onError ─────────────────────────────────────────────────────────────────

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    print(
      '[DEBUG] AuthInterceptor.onError: path=${err.requestOptions.path}, statusCode=${err.response?.statusCode}',
    );

    // Si ce n'est pas un 401 OU si c'est une route publique (OTP/Login), on ne fait rien
    if (err.response?.statusCode != 401 || _isPublicRoute(err.requestOptions.path)) {
      return handler.next(err);
    }

    // Éviter de boucler sur la route de refresh elle-même
    if (err.requestOptions.path.contains('/auth/refresh')) {
      await _expireSession();
      return handler.next(err);
    }

    if (_isRefreshing) {
      // Mettre en file d'attente et attendre le refresh en cours
      final completer = _PendingRequest(err.requestOptions);
      _pendingQueue.add(completer);
      try {
        final response = await completer.future;
        return handler.resolve(response);
      } catch (e) {
        return handler.next(err);
      }
    }

    _isRefreshing = true;

    try {
      final newToken = await _doRefresh();
      if (newToken == null) {
        _rejectPending();
        await _expireSession();
        return handler.next(err);
      }

      // Rejouer la requête originale avec le nouveau token
      final retried = await _retry(err.requestOptions, newToken);
      _resolvePending(retried);
      return handler.resolve(retried);
    } catch (_) {
      _rejectPending();
      await _expireSession();
      return handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  bool _isPublicRoute(String path) =>
      path.contains('/auth/phone') ||
      path.contains('/auth/refresh') ||
      path.contains('/auth/logout') ||
      path.contains('/auth/login');

  Future<String?> _doRefresh() async {
    final session = await AuthStorage.getStoredSession();
    if (session == null) return null;

    final deviceId = await DeviceService.getOrCreateDeviceId();

    try {
      final response = await _dio.post(
        '/auth/refresh',
        data: {'refreshToken': session.refreshToken, 'deviceId': deviceId},
        options: Options(headers: {'Authorization': null}),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;

        final newAccessToken = (data['access_token'] ?? data['accessToken'] ?? '').toString();
        final newRefreshToken = (data['refresh_token'] ?? data['refreshToken'] ?? '').toString();

        // Mettre à jour les tokens
        await TokenManager.updateAccessToken(newAccessToken);
        await AuthStorage.updateRefreshToken(newRefreshToken);

        return newAccessToken;
      }
    } catch (_) {}

    return null;
  }

  Future<Response<dynamic>> _retry(RequestOptions options, String newToken) {
    options.headers['Authorization'] = 'Bearer $newToken';
    return _dio.fetch(options);
  }

  Future<void> _expireSession() async {
    await TokenManager.clearAll();
    await AuthStorage.clearSession();
    onSessionExpired?.call();
  }

  void _resolvePending(Response response) {
    for (final pending in _pendingQueue) {
      pending.resolve(response);
    }
    _pendingQueue.clear();
  }

  void _rejectPending() {
    for (final pending in _pendingQueue) {
      pending.reject();
    }
    _pendingQueue.clear();
  }
}

// ── File d'attente des requêtes en attente de refresh ────────────────────────

class _PendingRequest {
  final RequestOptions options;
  final _completer = Completer<Response>();

  _PendingRequest(this.options);

  Future<Response> get future => _completer.future;

  void resolve(Response response) {
    if (!_completer.isCompleted) _completer.complete(response);
  }

  void reject() {
    if (!_completer.isCompleted) {
      _completer.completeError(Exception('Session expirée'));
    }
  }
}
