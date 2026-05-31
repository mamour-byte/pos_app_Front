/// Exceptions pour la couche données
/// Ces exceptions sont converties en Failures dans la couche domaine

abstract class DataException implements Exception {
  final String message;
  final int? statusCode;
  
  const DataException(this.message, {this.statusCode});
  
  @override
  String toString() => 'DataException: $message';
}

/// Exceptions réseau
class NetworkException extends DataException {
  const NetworkException(super.message, {super.statusCode});
  
  factory NetworkException.noConnection() {
    return const NetworkException('Pas de connexion internet');
  }
  
  factory NetworkException.timeout() {
    return const NetworkException('Timeout de connexion');
  }
  
  factory NetworkException.serverError({int? statusCode, String? message}) {
    return NetworkException(message ?? 'Erreur serveur', statusCode: statusCode);
  }
  
  factory NetworkException.tooManyRequests() {
    return const NetworkException('Trop de requêtes', statusCode: 429);
  }
}

/// Exceptions d'authentification
class AuthException extends DataException {
  const AuthException(super.message, {super.statusCode});
  
  factory AuthException.unauthorized() {
    return const AuthException('Non autorisé', statusCode: 401);
  }
  
  factory AuthException.tokenExpired() {
    return const AuthException('Token expiré', statusCode: 401);
  }
  
  factory AuthException.invalidCredentials() {
    return const AuthException('Identifiants invalides', statusCode: 401);
  }
  
  factory AuthException.sessionExpired() {
    return const AuthException('Session expirée', statusCode: 401);
  }
  
  factory AuthException.forbidden() {
    return const AuthException('Accès interdit', statusCode: 403);
  }
}

/// Exceptions de validation
class ValidationException extends DataException {
  final Map<String, dynamic>? fieldErrors;
  
  const ValidationException(super.message, {this.fieldErrors, super.statusCode});
  
  factory ValidationException.invalidInput(String field) {
    return ValidationException('Entrée invalide: $field', statusCode: 400);
  }
  
  factory ValidationException.requiredField(String field) {
    return ValidationException('Le champ $field est requis', statusCode: 400);
  }
  
  factory ValidationException.withErrors(Map<String, dynamic> errors) {
    return ValidationException('Erreurs de validation', 
      fieldErrors: errors, 
      statusCode: 400
    );
  }
}

/// Exceptions de ressources
class ResourceException extends DataException {
  const ResourceException(super.message, {super.statusCode});
  
  factory ResourceException.notFound(String resource) {
    return ResourceException('$resource non trouvé', statusCode: 404);
  }
  
  factory ResourceException.alreadyExists(String resource) {
    return ResourceException('$resource existe déjà', statusCode: 409);
  }
  
  factory ResourceException.conflict(String message) {
    return ResourceException(message, statusCode: 409);
  }
}

/// Exceptions de cache
class CacheException extends DataException {
  const CacheException(super.message);
  
  factory CacheException.notFound() {
    return const CacheException('Données non trouvées dans le cache');
  }
  
  factory CacheException.corrupted() {
    return const CacheException('Données du cache corrompues');
  }
  
  factory CacheException.writeError() {
    return const CacheException('Erreur d\'écriture dans le cache');
  }
}

/// Exceptions de parsing
class ParseException extends DataException {
  const ParseException(super.message);
  
  factory ParseException.invalidFormat(String type) {
    return ParseException('Format de données invalide pour $type');
  }
  
  factory ParseException.missingField(String field) {
    return ParseException('Champ manquant: $field');
  }
}

/// Exceptions de paiement
class PaymentException extends DataException {
  const PaymentException(super.message, {super.statusCode});
  
  factory PaymentException.failed() {
    return const PaymentException('Échec du paiement');
  }
  
  factory PaymentException.cancelled() {
    return const PaymentException('Paiement annulé');
  }
  
  factory PaymentException.providerError(String provider) {
    return PaymentException('Erreur du provider $provider');
  }
}