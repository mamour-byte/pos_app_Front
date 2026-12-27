import 'dart:convert';
import 'secure_storage_service.dart';

class AuthStorage {
  static const _refreshTokenKey = 'auth.refreshToken';
  static const _userKey = 'auth.user';
  static const _pinHashKey = 'auth.pinHash';
  static const _permissionsKey = 'auth.permissions';
  static const _subscriptionKey = 'auth.subscription';
  static const _storage = SecureStorageService.storage;

  /// Sauvegarde la session complète
  static Future<void> saveSession({
    required String refreshToken,
    required Map<String, dynamic> user,
    required String pinHash,
  }) async {
    await Future.wait([
      _storage.write(key: _refreshTokenKey, value: refreshToken),
      _storage.write(key: _userKey, value: jsonEncode(user)),
      _storage.write(key: _pinHashKey, value: pinHash),
    ]);
  }

  /// Récupère la session stockée
  static Future<StoredSession?> getStoredSession() async {
    final results = await Future.wait([
      _storage.read(key: _refreshTokenKey),
      _storage.read(key: _userKey),
      _storage.read(key: _pinHashKey),
    ]);

    final refreshToken = results[0] as String?;
    final userJson = results[1] as String?;
    final pinHash = results[2] as String?;

    if (refreshToken == null || userJson == null || pinHash == null) {
      return null;
    }

    try {
      final user = jsonDecode(userJson) as Map<String, dynamic>;
      return StoredSession(
        refreshToken: refreshToken,
        user: user,
        pinHash: pinHash,
      );
    } catch (e) {
      return null;
    }
  }

  /// Supprime toute la session
  static Future<void> clearSession() async {
    await Future.any([
      _storage.delete(key: _refreshTokenKey),
      _storage.delete(key: _userKey),
      _storage.delete(key: _pinHashKey),
    ]);
  }

  /// Met à jour le refresh token après rotation
  static Future<void> updateRefreshToken(String newRefreshToken) async {
    await _storage.write(key: _refreshTokenKey, value: newRefreshToken);
  }

  /// Sauvegarde les permissions de l'utilisateur
  static Future<void> savePermissions(List<String> permissions) async {
    await _storage.write(key: _permissionsKey, value: jsonEncode(permissions));
  }

  /// Récupère les permissions de l'utilisateur
  static Future<List<String>> getPermissions() async {
    final permissionsJson = await _storage.read(key: _permissionsKey);
    if (permissionsJson == null) {
      return [];
    }
    try {
      final permissions = jsonDecode(permissionsJson) as List<dynamic>;
      return permissions.map((p) => p.toString()).toList();
    } catch (e) {
      return [];
    }
  }

  /// Sauvegarde le statut de l'abonnement
  static Future<void> saveSubscription(
    Map<String, dynamic> subscription,
  ) async {
    await _storage.write(
      key: _subscriptionKey,
      value: jsonEncode(subscription),
    );
  }

  /// Récupère le statut de l'abonnement
  static Future<Map<String, dynamic>?> getSubscription() async {
    final subscriptionJson = await _storage.read(key: _subscriptionKey);
    if (subscriptionJson == null) {
      return null;
    }
    try {
      return jsonDecode(subscriptionJson) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }
}

class StoredSession {
  final String refreshToken;
  final Map<String, dynamic> user;
  final String pinHash;

  StoredSession({
    required this.refreshToken,
    required this.user,
    required this.pinHash,
  });
}
