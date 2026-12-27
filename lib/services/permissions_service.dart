import 'http_service.dart';

class PermissionsException implements Exception {
  final String message;
  final int? statusCode;

  PermissionsException(this.message, {this.statusCode});

  @override
  String toString() => 'PermissionsException: $message';
}

/// Récupère les permissions de l'utilisateur connecté
Future<List<String>> fetchUserPermissions() async {
  try {
    final response = await HttpService().get('/users/me/permissions');

    switch (response.statusCode) {
      case 200:
        final data = response.data;
        if (data is List) {
          return data.map((item) => item.toString()).toList();
        }
        throw PermissionsException('Format de réponse invalide');
      case 401:
        throw PermissionsException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw PermissionsException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw PermissionsException(error.message);
  }
}

/// Vérifie si l'utilisateur a une permission spécifique
/// Cette fonction est utilitaire pour vérifier localement
bool hasPermission(List<String> userPermissions, String permission) {
  return userPermissions.contains(permission);
}

/// Vérifie si l'utilisateur a au moins une des permissions spécifiées
bool hasAnyPermission(List<String> userPermissions, List<String> permissions) {
  return permissions.any((permission) => userPermissions.contains(permission));
}

/// Vérifie si l'utilisateur a toutes les permissions spécifiées
bool hasAllPermissions(List<String> userPermissions, List<String> permissions) {
  return permissions.every((permission) => userPermissions.contains(permission));
}
