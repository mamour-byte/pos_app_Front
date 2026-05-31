import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository {
  static const _printerIpKey = 'printer_ip';

  Future<String?> getPrinterIp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_printerIpKey);
  }

  Future<void> setPrinterIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_printerIpKey, ip);
  }
}
