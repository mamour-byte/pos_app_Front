import 'package:shared_preferences/shared_preferences.dart';
import '../core/security/auth_storage.dart' as core_auth_storage;
import '../core/security/secure_storage_service.dart';
import '../core/security/token_manager.dart';

/// Stockage du JWT dans le trousseau securise (Keychain / Keystore).
/// Migre automatiquement les anciens tokens encore en SharedPreferences.
class AuthStorage {
  AuthStorage._();

  static const _legacyPrefKey = 'token';

  static Future<String?> getToken() async {
    final token = await TokenManager.getAccessToken();
    if (token != null && token.isNotEmpty) return token;

    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(_legacyPrefKey);
    if (legacy != null && legacy.isNotEmpty) {
      await SecureStorageService.setAccessToken(legacy);
      await prefs.remove(_legacyPrefKey);
      return legacy;
    }

    return null;
  }

  static Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyPrefKey);
    await TokenManager.updateAccessToken(token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyPrefKey);
    await TokenManager.clearAll();
  }

  static Future<void> clearHttpCache({String? userId, String? token}) async {
    final prefs = await SharedPreferences.getInstance();
    final prefixes = <String>[
      if (userId != null && userId.isNotEmpty) 'cache_user_${userId}_',
      if (token != null && token.isNotEmpty)
        'cache_token_${_stableHash(token)}_',
      'cache_guest_',
    ];

    final cacheKeys = prefs.getKeys().where((key) {
      return prefixes.any(key.startsWith);
    }).toList();

    for (final key in cacheKeys) {
      await prefs.remove(key);
      await prefs.remove('${key}_time');
    }

    final legacyKeys = prefs
        .getKeys()
        .where((key) => key.startsWith('cache_/') || key.startsWith('cache__'))
        .toList();

    for (final key in legacyKeys) {
      await prefs.remove(key);
      await prefs.remove('${key}_time');
    }
  }

  /// Deconnexion complete : token + cache HTTP + identifiant utilisateur.
  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('UserId');
    final token = await getToken();

    await clearToken();
    await core_auth_storage.AuthStorage.clearSession();
    await clearHttpCache(userId: userId, token: token);

    await prefs.remove('UserId');
  }

  static String _stableHash(String input) {
    var hash = 2166136261;
    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash.toRadixString(16);
  }
}
