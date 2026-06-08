import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'device_service.dart';

class PinService {
  static const _pinHashKey = 'auth.pinHash';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Hash le PIN avec SHA-256 + un sel fixe lié au deviceId
  static Future<String> hashPin(String pin, String deviceId) async {
    final input = '$pin:$deviceId:pos-app-salt';
    final bytes = utf8.encode(input);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  /// Sauvegarde le hash du PIN
  static Future<void> savePinHash(String pinHash) async {
    await _storage.write(key: _pinHashKey, value: pinHash);
  }

  /// Récupère le hash du PIN stocké
  static Future<String?> getStoredPinHash() async {
    return await _storage.read(key: _pinHashKey);
  }

  /// Vérifie si le PIN correspond au hash stocké
  static Future<bool> verifyPin(String pin, String deviceId) async {
    final stored = await getStoredPinHash();
    print('[DEBUG] PinService.verifyPin: storedHash exists=${stored != null}');
    
    if (stored == null) return false;
    
    final hash = await hashPin(pin, deviceId);
    final isValid = hash == stored;
    
    if (!isValid) {
      print('[DEBUG] PinService.verifyPin: Mismatch! inputPinLen=${pin.length}, deviceId=$deviceId');
    } else {
      print('[DEBUG] PinService.verifyPin: Success');
    }
    
    return isValid;
  }

  /// Supprime le hash du PIN
  static Future<void> clearPin() async {
    await _storage.delete(key: _pinHashKey);
  }
}
