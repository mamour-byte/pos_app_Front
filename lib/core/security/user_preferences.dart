import 'package:shared_preferences/shared_preferences.dart';

class UserPreferences {
  static const String _phoneNumberKey = 'user_phone_number';
  static const String _userNameKey = 'user_name';
  static const String _userAvatarKey = 'user_avatar';

  /// Sauvegarder les informations de l'utilisateur pour la connexion biométrique/PIN
  static Future<void> saveUserInfo({
    required String phoneNumber,
    required String userName,
    String? avatar,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_phoneNumberKey, phoneNumber);
    await prefs.setString(_userNameKey, userName);
    if (avatar != null) {
      await prefs.setString(_userAvatarKey, avatar);
    }
  }

  /// Récupérer le numéro de téléphone de l'utilisateur
  static Future<String?> getPhoneNumber() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_phoneNumberKey);
  }

  /// Récupérer le nom de l'utilisateur
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  /// Récupérer l'avatar de l'utilisateur
  static Future<String?> getUserAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userAvatarKey);
  }

  /// Supprimer les informations de l'utilisateur (déconnexion)
  static Future<void> clearUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_phoneNumberKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userAvatarKey);
  }

  /// Vérifier si les informations de l'utilisateur sont stockées
  static Future<bool> hasUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_phoneNumberKey);
  }
}
