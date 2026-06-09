import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction du stockage sécurisé (Keychain iOS / Keystore Android).
/// Toutes les clés sensibles passent par ici.
class SecureStorageService {
  SecureStorageService._();

  static const _accessTokenKey  = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';

  // Clés legacy à migrer
  static const _legacyTokenKey  = 'token';

  // Instance unique partagée pour tout le projet
  static const storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // ── Access token ────────────────────────────────────────────────────────────

  static Future<String?> getAccessToken() async {
    final token = await storage.read(key: _accessTokenKey);
    if (token != null && token.isNotEmpty) return token;

    return null;
  }

  static Future<void> setAccessToken(String token) =>
      storage.write(key: _accessTokenKey, value: token);

  static Future<void> deleteAccessToken() =>
      storage.delete(key: _accessTokenKey);

  // ── Refresh token ───────────────────────────────────────────────────────────

  static Future<String?> getRefreshToken() =>
      storage.read(key: _refreshTokenKey);

  static Future<void> setRefreshToken(String token) =>
      storage.write(key: _refreshTokenKey, value: token);

  static Future<void> deleteRefreshToken() =>
      storage.delete(key: _refreshTokenKey);

  // ── Session complète ────────────────────────────────────────────────────────

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await setAccessToken(accessToken);
    await setRefreshToken(refreshToken);
  }

  static Future<void> clearTokens() async {
    await deleteAccessToken();
    await deleteRefreshToken();
    await storage.delete(key: _legacyTokenKey);
  }

  static Future<bool> hasValidSession() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
