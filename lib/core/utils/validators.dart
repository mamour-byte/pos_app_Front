/// Utilitaires de validation centralisés
/// Contient toutes les méthodes de validation pour l'application
class Validators {
  Validators._();

  /// Valide un email
  /// 
  /// Retourne true si l'email est valide, false sinon
  static bool isValidEmail(String email) {
    if (email.isEmpty) return false;
    
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  /// Valide un nom
  /// 
  /// [name] - Le nom à valider
  /// [minLength] - Longueur minimale requise (défaut: 2)
  /// Retourne true si le nom est valide, false sinon
  static bool isValidName(String name, {int minLength = 2}) {
    if (name.isEmpty) return false;
    return name.trim().length >= minLength;
  }

  /// Valide qu'un champ requis n'est pas vide
  /// 
  /// [value] - La valeur à valider
  /// Retourne true si la valeur n'est pas vide, false sinon
  static bool isRequired(String? value) {
    return value != null && value.trim().isNotEmpty;
  }

  /// Valide un mot de passe
  /// 
  /// [password] - Le mot de passe à valider
  /// [minLength] - Longueur minimale requise (défaut: 6)
  /// Retourne true si le mot de passe est valide, false sinon
  static bool isValidPassword(String password, {int minLength = 6}) {
    if (password.isEmpty) return false;
    return password.length >= minLength;
  }

  /// Valide un numéro de téléphone
  /// 
  /// [phone] - Le numéro de téléphone à valider
  /// Retourne true si le numéro est valide, false sinon
  static bool isValidPhone(String phone) {
    if (phone.isEmpty) return false;
    
    // Accepte les formats internationaux et locaux
    final phoneRegex = RegExp(r'^[\+]?[(]?[0-9]{3}[)]?[-\s\.]?[0-9]{3}[-\s\.]?[0-9]{4,6}$');
    return phoneRegex.hasMatch(phone);
  }

  /// Valide une URL
  /// 
  /// [url] - L'URL à valider
  /// Retourne true si l'URL est valide, false sinon
  static bool isValidUrl(String url) {
    if (url.isEmpty) return false;
    
    final urlRegex = RegExp(
      r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)'
    );
    return urlRegex.hasMatch(url);
  }

  /// Valide qu'au moins un champ fourni n'est pas null
  /// 
  /// [fields] - Liste des champs à vérifier
  /// Retourne true si au moins un champ n'est pas null, false sinon
  static bool hasAtLeastOneField(List<dynamic> fields) {
    return fields.any((field) => field != null);
  }
}
