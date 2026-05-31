import 'dart:convert';
import 'secure_storage_service.dart';

/// Gère le cycle de vie des tokens JWT.
/// Fournit save/get/clear et détection d'expiration sans dépendance externe.
class TokenManager {
  TokenManager._();

  // ── Persistance ─────────────────────────────────────────────────────────────

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) =>
      SecureStorageService.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

  static Future<String?> getAccessToken() =>
      SecureStorageService.getAccessToken();

  static Future<String?> getRefreshToken() =>
      SecureStorageService.getRefreshToken();

  static Future<void> updateAccessToken(String token) =>
      SecureStorageService.setAccessToken(token);

  static Future<void> clearAll() => SecureStorageService.clearTokens();

  static Future<bool> hasSession() => SecureStorageService.hasValidSession();

  // ── Décodage JWT ─────────────────────────────────────────────────────────────

  /// Décode le payload d'un JWT sans vérifier la signature.
  static Map<String, dynamic>? decodePayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      // Base64url → Base64 standard
      var payload = parts[1];
      payload = payload.replaceAll('-', '+').replaceAll('_', '/');
      // Padding
      while (payload.length % 4 != 0) {
        payload += '=';
      }

      final decoded = utf8.decode(base64Decode(payload));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Retourne true si le token est expiré ou invalide.
  static bool isExpired(String token) {
    final payload = decodePayload(token);
    if (payload == null) return true;

    final exp = payload['exp'];
    if (exp == null) return false; // pas d'expiration définie

    final expiry = DateTime.fromMillisecondsSinceEpoch((exp as int) * 1000);
    // Marge de 30 secondes pour éviter les race conditions
    return DateTime.now().isAfter(expiry.subtract(const Duration(seconds: 30)));
  }

  /// Retourne true si le access token actuel est expiré.
  static Future<bool> isAccessTokenExpired() async {
    final token = await getAccessToken();
    if (token == null) return true;
    return isExpired(token);
  }
}
