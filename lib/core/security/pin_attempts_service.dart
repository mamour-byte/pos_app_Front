import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PinAttemptsService {
  static const _attemptsKey = 'auth.pinAttempts';
  static const _lockoutKey = 'auth.pinLockoutUntil';
  static const _maxAttempts = 5;
  static const _lockoutMs = 15 * 60 * 1000; // 15 minutes
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Enregistre une tentative échouée
  /// Retourne {locked: true} si le compte est bloqué
  static Future<PinAttemptsResult> recordFailedAttempt() async {
    final currentStr = await _storage.read(key: _attemptsKey) ?? '0';
    final current = int.tryParse(currentStr) ?? 0;
    final newCount = current + 1;

    await _storage.write(key: _attemptsKey, value: newCount.toString());

    if (newCount >= _maxAttempts) {
      final lockUntil = DateTime.now().millisecondsSinceEpoch + _lockoutMs;
      await _storage.write(key: _lockoutKey, value: lockUntil.toString());
      return PinAttemptsResult(locked: true, remaining: 0);
    }

    return PinAttemptsResult(
      locked: false,
      remaining: _maxAttempts - newCount,
    );
  }

  /// Vérifie si le compte est bloqué
  static Future<LockoutStatus> isLockedOut() async {
    final lockUntilStr = await _storage.read(key: _lockoutKey);
    if (lockUntilStr == null) {
      return LockoutStatus(locked: false);
    }

    final lockUntil = int.tryParse(lockUntilStr) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (now < lockUntil) {
      return LockoutStatus(
        locked: true,
        remainingMs: lockUntil - now,
      );
    }

    // Lockout expiré, réinitialiser
    await clearAttempts();
    return LockoutStatus(locked: false);
  }

  /// Réinitialise les tentatives après succès
  static Future<void> clearAttempts() async {
    await Future.any([
      _storage.delete(key: _attemptsKey),
      _storage.delete(key: _lockoutKey),
    ]);
  }
}

class PinAttemptsResult {
  final bool locked;
  final int remaining;

  PinAttemptsResult({required this.locked, required this.remaining});
}

class LockoutStatus {
  final bool locked;
  final int? remainingMs;

  LockoutStatus({required this.locked, this.remainingMs});
}
