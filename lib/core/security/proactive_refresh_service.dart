import 'dart:async';
import 'package:dio/dio.dart';
import 'token_manager.dart';
import 'auth_storage.dart';
import 'device_service.dart';

/// Service de rafraîchissement proactif des tokens.
/// Vérifie périodiquement si le token va expirer et le rafraîchit automatiquement
/// avant l'expiration pour éviter les 401 et les reconnexions OTP.
class ProactiveRefreshService {
  ProactiveRefreshService._();

  static Timer? _refreshTimer;
  static Dio? _dio;
  static bool _isRefreshing = false;

  /// Initialise le service de refresh proactif avec une instance Dio configurée.
  /// Doit être appelé au démarrage de l'application.
  static void initialize(Dio dioInstance) {
    stop(); // Arrêter tout timer existant
    _dio = dioInstance;
    _startPeriodicCheck();
  }

  /// Arrête le service de refresh proactif.
  static void stop() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  /// Démarre la vérification périodique (toutes les minutes)
  static void _startPeriodicCheck() {
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) async {
      await _checkAndRefreshIfNeeded();
    });
  }

  /// Vérifie si le token expire bientôt et le rafraîchit si nécessaire
  static Future<void> _checkAndRefreshIfNeeded() async {
    if (_isRefreshing) return;

    // Vérifier si l'utilisateur a une session
    final session = await AuthStorage.getStoredSession();
    if (session == null || session.refreshToken.isEmpty) {
      return;
    }

    // Vérifier si le token expire bientôt (dans les 15 minutes)
    final isExpiringSoon = await TokenManager.isAccessTokenExpiringSoon(
      threshold: const Duration(minutes: 15),
    );

    if (!isExpiringSoon) {
      return;
    }

    print('[ProactiveRefresh] Token expiring soon, refreshing...');
    await _performRefresh();
  }

  /// Effectue le refresh du token
  static Future<bool> _performRefresh() async {
    if (_isRefreshing) return false;
    _isRefreshing = true;

    try {
      final session = await AuthStorage.getStoredSession();
      if (session == null) {
        print('[ProactiveRefresh] No session found');
        return false;
      }

      final deviceId = await DeviceService.getOrCreateDeviceId();

      final response = await _dio!.post(
        '/auth/refresh',
        data: {'refreshToken': session.refreshToken, 'deviceId': deviceId},
        options: Options(headers: {'Authorization': null}),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;

        final newAccessToken =
            (data['access_token'] ?? data['accessToken'] ?? '').toString();
        final newRefreshToken =
            (data['refresh_token'] ?? data['refreshToken'] ?? '').toString();

        // Mettre à jour les tokens
        await TokenManager.updateAccessToken(newAccessToken);
        await AuthStorage.updateRefreshToken(newRefreshToken);
        await TokenManager.saveTokens(
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
        );

        print('[ProactiveRefresh] Token refreshed successfully');
        return true;
      }
    } catch (e) {
      print('[ProactiveRefresh] Refresh failed: $e');
      // Ne pas nettoyer la session ici - laisser l'intercepteur gérer les 401
    } finally {
      _isRefreshing = false;
    }

    return false;
  }

  /// Force un refresh immédiat (utile pour les tests ou situations spécifiques)
  static Future<bool> forceRefresh() async {
    return await _performRefresh();
  }

  /// Retourne true si le service est actif
  static bool get isActive => _refreshTimer != null && _refreshTimer!.isActive;
}
