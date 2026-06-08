import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DeviceService {
  static const _deviceIdKey = 'auth.deviceId';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Génère ou récupère l'UUID unique de l'appareil
  /// Généré une seule fois à la première ouverture de l'app
  static Future<String> getOrCreateDeviceId() async {
    String? deviceId = await _storage.read(key: _deviceIdKey);

    if (deviceId == null) {
      deviceId = _generateUUID();
      print('[DEBUG] DeviceService: No deviceId found, generating new: $deviceId');
      await _storage.write(key: _deviceIdKey, value: deviceId);
    } else {
      print('[DEBUG] DeviceService: Existing deviceId found: $deviceId');
    }

    return deviceId;
  }

  /// Génère un UUID v4
  static String _generateUUID() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    
    // Set version (4) and variant bits
    bytes[6] = (bytes[6] & 0x0F) | 0x40; // Version 4
    bytes[8] = (bytes[8] & 0x3F) | 0x80; // Variant 1

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');
    return [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20, 32),
    ].join('-');
  }

  /// Supprime le deviceId (utile pour tests)
  static Future<void> clearDeviceId() async {
    await _storage.delete(key: _deviceIdKey);
  }
}
