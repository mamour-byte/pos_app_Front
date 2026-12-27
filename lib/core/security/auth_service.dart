import 'package:dio/dio.dart';
import 'device_service.dart';
import 'auth_storage.dart';
import 'pin_service.dart';

import '../security/token_manager.dart';
import '../../services/permissions_service.dart';

class AuthService {
  final Dio dio;
  final List<Function()> _pendingQueue = [];
  bool _isRefreshing = false;

  AuthService({required this.dio});

  /// Définit l'accessToken
  Future<void> setAccessToken(String token) async {
    await TokenManager.updateAccessToken(token);
  }

  /// Efface l'accessToken
  Future<void> clearAccessToken() async {
    await TokenManager.clearAll();
  }

  /// Vérifie si l'utilisateur est authentifié
  Future<bool> get isAuthenticated async {
    final token = await TokenManager.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  /// Rafraîchit les tokens JWT
  Future<RefreshResult> refreshTokens() async {
    if (_isRefreshing) {
      return RefreshResult(
        success: false,
        error: 'Refresh already in progress',
      );
    }
    _isRefreshing = true;

    final session = await AuthStorage.getStoredSession();
    if (session == null) {
      return RefreshResult(success: false, error: 'No session found');
    }

    final deviceId = await DeviceService.getOrCreateDeviceId();

    try {
      final response = await dio.post(
        '/auth/refresh',
        data: {'refreshToken': session.refreshToken, 'deviceId': deviceId},
      );

      final data = response.data as Map<String, dynamic>;
      final newAccessToken = (data['access_token'] ?? data['accessToken'] ?? '')
          .toString();
      final newRefreshToken =
          (data['refresh_token'] ?? data['refreshToken'] ?? '').toString();

      // Mettre à jour l'accessToken
      await setAccessToken(newAccessToken);

      // Mettre à jour le refresh token stocké
      await AuthStorage.updateRefreshToken(newRefreshToken);
      await TokenManager.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );

      // Exécuter les requêtes en attente
      for (final callback in _pendingQueue) {
        callback();
      }
      _pendingQueue.clear();

      return RefreshResult(success: true);
    } catch (e) {
      // Refresh échoué - nettoyer la queue
      for (final callback in _pendingQueue) {
        callback();
      }
      _pendingQueue.clear();

      return RefreshResult(success: false, error: e.toString());
    } finally {
      _isRefreshing = false;
    }
  }

  /// Déverrouille l'app avec le PIN
  Future<PinUnlockResult> unlockWithPin(String pin) async {
    final deviceId = await DeviceService.getOrCreateDeviceId();
    final isValid = await PinService.verifyPin(pin, deviceId);

    if (!isValid) {
      return PinUnlockResult(success: false);
    }

    // PIN valide localement → rafraîchir le JWT en arrière-plan
    final session = await AuthStorage.getStoredSession();
    if (session?.refreshToken != null) {
      try {
        final result = await refreshTokens();
        if (!result.success) {
          // Refresh échoué (hors-ligne ou token révoqué)
          // L'app fonctionne quand même en mode hors-ligne avec l'ancien accessToken si disponible
          // Si le refresh token est révoqué, forcer re-connexion OTP au prochain accès réseau
        }
      } catch (e) {
        // Erreur de refresh - continuer quand même
      }
    }

    return PinUnlockResult(success: true);
  }

  /// Déverrouille l'app avec la biométrie (on fait confiance au résultat local_auth)
  Future<PinUnlockResult> unlockWithBiometrics() async {
    final session = await AuthStorage.getStoredSession();
    if (session?.refreshToken != null) {
      try {
        await refreshTokens();
      } catch (e) {
        // Erreur réseau, mais on laisse entrer car la biométrie est valide localement
      }
    }
    return PinUnlockResult(success: true);
  }

  /// Connexion OTP sur nouvel appareil
  Future<LoginResult> loginWithOtp({
    required String phoneNumber,
    required String pin,
    required String otpToken,
  }) async {
    final deviceId = await DeviceService.getOrCreateDeviceId();

    try {
      final response = await dio.post(
        '/auth/phone/login/new-device',
        data: {
          'phoneNumber': phoneNumber,
          'pin': pin,
          'otpToken': otpToken,
          'deviceId': deviceId,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final accessToken = (data['access_token'] ?? data['accessToken'] ?? '')
          .toString();
      final refreshToken = (data['refresh_token'] ?? data['refreshToken'] ?? '')
          .toString();
      final user = (data['user'] ?? data) as Map<String, dynamic>;

      // Hasher le PIN localement
      final pinHash = await PinService.hashPin(pin, deviceId);
      print(
        '[DEBUG] AuthService.loginWithOtp: Generated pinHash for save: $pinHash (deviceId: $deviceId)',
      );

      // Sauvegarder la session
      await AuthStorage.saveSession(
        refreshToken: refreshToken,
        user: user,
        pinHash: pinHash,
      );

      await TokenManager.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      // Mettre l'accessToken
      await setAccessToken(accessToken);

      // Charger les permissions de l'utilisateur
      try {
        final permissions = await fetchUserPermissions();
        print('[DEBUG] Permissions loaded: $permissions');
        // Sauvegarder les permissions localement
        await AuthStorage.savePermissions(permissions);
      } catch (e) {
        print('[DEBUG] Failed to load permissions: $e');
        // Continuer même si les permissions échouent
      }

      return LoginResult(success: true, user: user);
    } on DioException catch (e) {
      return LoginResult(
        success: false,
        error: e.message,
        statusCode: e.response?.statusCode,
        errorData: e.response?.data is Map<String, dynamic>
            ? e.response?.data
            : null,
      );
    } catch (e) {
      return LoginResult(success: false, error: e.toString());
    }
  }

  /// Inscription
  Future<LoginResult> register({
    required String phoneNumber,
    required String pin,
    required String otpToken,
    required Map<String, dynamic> companyData,
  }) async {
    final deviceId = await DeviceService.getOrCreateDeviceId();

    try {
      final response = await dio.post(
        '/auth/phone/register',
        data: {
          'phoneNumber': phoneNumber,
          'pin': pin,
          'otpToken': otpToken,
          'deviceId': deviceId,
          ...companyData,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final accessToken = (data['access_token'] ?? data['accessToken'] ?? '')
          .toString();
      final refreshToken = (data['refresh_token'] ?? data['refreshToken'] ?? '')
          .toString();
      final user = (data['user'] ?? data) as Map<String, dynamic>;

      // Hasher le PIN localement
      final pinHash = await PinService.hashPin(pin, deviceId);
      print(
        '[DEBUG] AuthService.loginWithOtp: Generated pinHash for save: $pinHash (deviceId: $deviceId)',
      );

      // Sauvegarder la session
      await AuthStorage.saveSession(
        refreshToken: refreshToken,
        user: user,
        pinHash: pinHash,
      );

      await TokenManager.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      // Mettre l'accessToken
      await setAccessToken(accessToken);

      // Charger les permissions de l'utilisateur
      try {
        final permissions = await fetchUserPermissions();
        print('[DEBUG] Permissions loaded: $permissions');
        // Sauvegarder les permissions localement
        await AuthStorage.savePermissions(permissions);
      } catch (e) {
        print('[DEBUG] Failed to load permissions: $e');
        // Continuer même si les permissions échouent
      }

      return LoginResult(success: true, user: user);
    } on DioException catch (e) {
      return LoginResult(
        success: false,
        error: e.message,
        statusCode: e.response?.statusCode,
        errorData: e.response?.data is Map<String, dynamic>
            ? e.response?.data
            : null,
      );
    } catch (e) {
      return LoginResult(success: false, error: e.toString());
    }
  }

  /// Déconnexion compte (efface tout)
  Future<void> logout() async {
    final session = await AuthStorage.getStoredSession();
    final deviceId = await DeviceService.getOrCreateDeviceId();

    if (session?.refreshToken != null) {
      try {
        // Révoquer côté serveur
        await dio.post(
          '/auth/logout-device',
          data: {'refreshToken': session!.refreshToken, 'deviceId': deviceId},
        );
      } catch (e) {
        // Continuer même si le réseau est indisponible
      }
    }

    // Effacer localement
    await AuthStorage.clearSession();
    await clearAccessToken();
  }

  /// Verrouillage app
  Future<void> lockApp() async {
    await TokenManager.updateAccessToken('');
  }

  /// Réinitialisation du PIN via OTP
  Future<ResetPinResult> resetPin({
    required String phoneNumber,
    required String newPin,
    required String otpToken,
  }) async {
    try {
      // 1. Nettoyer localement AVANT pour éviter que l'intercepteur ne tente un refresh
      // si une requête réseau part en parallèle ou si le resetPin lui-même échoue.
      await clearAccessToken();
      await AuthStorage.clearSession();

      // 2. Réinitialiser le PIN côté serveur
      await dio.post(
        '/auth/phone/pin/reset',
        data: {'phoneNumber': phoneNumber, 'pin': newPin, 'otpToken': otpToken},
      );

      // 3. Reconnecter avec le nouveau PIN pour obtenir de nouveaux tokens
      final deviceId = await DeviceService.getOrCreateDeviceId();
      final response = await dio.post(
        '/auth/phone/login/new-device',
        data: {
          'phoneNumber': phoneNumber,
          'pin': newPin,
          'otpToken': otpToken,
          'deviceId': deviceId,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final accessToken = (data['access_token'] ?? data['accessToken'] ?? '')
          .toString();
      final refreshToken = (data['refresh_token'] ?? data['refreshToken'] ?? '')
          .toString();
      final user = (data['user'] ?? data) as Map<String, dynamic>;

      // 4. Mettre à jour le hash PIN local et sauvegarder la nouvelle session
      final pinHash = await PinService.hashPin(newPin, deviceId);
      await AuthStorage.saveSession(
        refreshToken: refreshToken,
        user: user,
        pinHash: pinHash,
      );

      await TokenManager.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      await setAccessToken(accessToken);

      return ResetPinResult(success: true);
    } catch (e) {
      return ResetPinResult(success: false, error: e.toString());
    }
  }

  /// Détermine l'état initial de l'app
  Future<AppState> determineInitialState() async {
    final session = await AuthStorage.getStoredSession();
    if (session == null) {
      return AppState.otpScreen;
    }
    return AppState.pinScreen;
  }
}

// Types de résultats
class RefreshResult {
  final bool success;
  final String? error;
  RefreshResult({required this.success, this.error});
}

class PinUnlockResult {
  final bool success;
  PinUnlockResult({required this.success});
}

class LoginResult {
  final bool success;
  final Map<String, dynamic>? user;
  final String? error;
  final int? statusCode;
  final Map<String, dynamic>? errorData;

  LoginResult({
    required this.success,
    this.user,
    this.error,
    this.statusCode,
    this.errorData,
  });
}

class ResetPinResult {
  final bool success;
  final String? error;
  ResetPinResult({required this.success, this.error});
}

enum AppState { loading, pinScreen, otpScreen, authenticated }
