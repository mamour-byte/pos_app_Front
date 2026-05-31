/// Classes pour représenter les échecs de manière typée
/// Permet une gestion d'erreur structurée dans toute l'application

abstract class Failure {
  final String message;
  final int? statusCode;
  
  const Failure(this.message, {this.statusCode});
  
  @override
  String toString() => 'Failure: $message';
}

/// Échecs liés au réseau
class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.statusCode});
  
  factory NetworkFailure.noConnection() {
    return const NetworkFailure('Pas de connexion internet');
  }
  
  factory NetworkFailure.timeout() {
    return const NetworkFailure('Le serveur met trop de temps à répondre');
  }
  
  factory NetworkFailure.serverError({int? statusCode}) {
    return NetworkFailure('Erreur serveur', statusCode: statusCode);
  }
  
  factory NetworkFailure.unknown() {
    return const NetworkFailure('Erreur réseau inconnue');
  }
}

/// Échecs liés à l'authentification
class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.statusCode});
  
  factory AuthFailure.unauthorized() {
    return const AuthFailure('Non autorisé', statusCode: 401);
  }
  
  factory AuthFailure.tokenExpired() {
    return const AuthFailure('Token expiré', statusCode: 401);
  }
  
  factory AuthFailure.invalidCredentials() {
    return const AuthFailure('Identifiants invalides', statusCode: 401);
  }
  
  factory AuthFailure.sessionExpired() {
    return const AuthFailure('Session expirée', statusCode: 401);
  }
  
  factory AuthFailure.forbidden() {
    return const AuthFailure('Accès interdit', statusCode: 403);
  }
}

/// Échecs de validation
class ValidationFailure extends Failure {
  final Map<String, String>? fieldErrors;
  
  const ValidationFailure(super.message, {this.fieldErrors, super.statusCode});
  
  factory ValidationFailure.invalidInput(String field) {
    return ValidationFailure('Entrée invalide: $field');
  }
  
  factory ValidationFailure.requiredField(String field) {
    return ValidationFailure('Le champ $field est requis');
  }
  
  factory ValidationFailure.withErrors(Map<String, String> errors) {
    return ValidationFailure('Erreurs de validation', fieldErrors: errors, statusCode: 400);
  }
}

/// Échecs liés aux ressources (not found, etc.)
class ResourceFailure extends Failure {
  const ResourceFailure(super.message, {super.statusCode});
  
  factory ResourceFailure.notFound(String resource) {
    return ResourceFailure('$resource non trouvé', statusCode: 404);
  }
  
  factory ResourceFailure.alreadyExists(String resource) {
    return ResourceFailure('$resource existe déjà', statusCode: 409);
  }
  
  factory ResourceFailure.conflict(String message) {
    return ResourceFailure(message, statusCode: 409);
  }
}

/// Échecs liés au cache
class CacheFailure extends Failure {
  const CacheFailure(super.message);
  
  factory CacheFailure.notFound() {
    return const CacheFailure('Données non trouvées dans le cache');
  }
  
  factory CacheFailure.corrupted() {
    return const CacheFailure('Données du cache corrompues');
  }
  
  factory CacheFailure.writeError() {
    return const CacheFailure('Erreur d\'écriture dans le cache');
  }
}

/// Échecs liés à l'abonnement
class SubscriptionFailure extends Failure {
  const SubscriptionFailure(super.message, {super.statusCode});
  
  factory SubscriptionFailure.inactive() {
    return const SubscriptionFailure('Abonnement inactif');
  }
  
  factory SubscriptionFailure.expired() {
    return const SubscriptionFailure('Abonnement expiré');
  }
  
  factory SubscriptionFailure.paymentFailed() {
    return const SubscriptionFailure('Échec du paiement');
  }
  
  factory SubscriptionFailure.planNotFound() {
    return const SubscriptionFailure('Plan non trouvé');
  }
}

/// Échecs liés aux permissions
class PermissionFailure extends Failure {
  const PermissionFailure(super.message, {super.statusCode});
  
  factory PermissionFailure.denied() {
    return const PermissionFailure('Permission refusée');
  }
  
  factory PermissionFailure.insufficient() {
    return const PermissionFailure('Permissions insuffisantes');
  }
}

/// Échec générique
class UnknownFailure extends Failure {
  const UnknownFailure(super.message, {super.statusCode});
  
  factory UnknownFailure.fromException(dynamic exception) {
    return UnknownFailure('Erreur inconnue: ${exception.toString()}');
  }
}

/// Utilitaire pour convertir les erreurs HTTP en Failures
class FailureMapper {
  static Failure fromStatusCode(int statusCode, String message) {
    switch (statusCode) {
      case 400:
        return ValidationFailure(message, statusCode: statusCode);
      case 401:
        return AuthFailure.unauthorized();
      case 403:
        return AuthFailure.forbidden();
      case 404:
        return ResourceFailure.notFound('Ressource');
      case 409:
        return ResourceFailure.conflict(message);
      case 429:
        return const NetworkFailure('Trop de requêtes', statusCode: 429);
      case 500:
      case 502:
      case 503:
        return NetworkFailure.serverError(statusCode: statusCode);
      default:
        return UnknownFailure(message, statusCode: statusCode);
    }
  }
  
  static Failure fromException(dynamic exception) {
    if (exception is Failure) {
      return exception;
    }
    
    if (exception is NetworkFailure) {
      return exception;
    }
    
    return UnknownFailure.fromException(exception);
  }
}