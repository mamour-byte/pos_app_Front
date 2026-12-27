import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/security/auth_storage.dart';
import '../../../services/permissions_service.dart';
import '../providers.dart';
import '../../../domain/entities/user.dart';

class UserPermissionsNotifier extends StateNotifier<List<String>> {
  UserPermissionsNotifier() : super([]);

  /// Initialise les permissions à partir du stockage sécurisé local,
  /// puis tente de les actualiser à partir de l'API si possible.
  Future<void> initialize() async {
    // 1. Lire depuis le stockage local sécurisé
    final cached = await AuthStorage.getPermissions();
    state = cached;

    // 2. Tenter de rafraîchir depuis le serveur
    try {
      final fresh = await fetchUserPermissions();
      await AuthStorage.savePermissions(fresh);
      state = fresh;
      print('[DEBUG] UserPermissionsNotifier: loaded fresh permissions: $fresh');
    } catch (e) {
      print('[DEBUG] UserPermissionsNotifier: failed to refresh permissions, keeping local cache: $e');
    }
  }

  /// Force le rafraîchissement depuis le serveur
  Future<void> refresh() async {
    try {
      final fresh = await fetchUserPermissions();
      await AuthStorage.savePermissions(fresh);
      state = fresh;
    } catch (e) {
      print('[DEBUG] UserPermissionsNotifier: refresh failed: $e');
      rethrow;
    }
  }

  /// Vide les permissions de l'état
  void clear() {
    state = [];
  }
}

// Provider global pour les permissions de l'utilisateur
final userPermissionsProvider =
    StateNotifierProvider<UserPermissionsNotifier, List<String>>((ref) {
  return UserPermissionsNotifier();
});

// Provider pour vérifier si l'utilisateur a une permission spécifique
final hasPermissionProvider = Provider.family<bool, String>((ref, permission) {
  final authState = ref.watch(authProvider);
  final user = authState.user;

  // L'administrateur a toujours toutes les permissions
  if (user != null && user.role == UserRole.admin) {
    return true;
  }

  final permissions = ref.watch(userPermissionsProvider);
  return permissions.contains(permission);
});

// Provider pour vérifier si l'utilisateur a au moins une des permissions
final hasAnyPermissionProvider =
    Provider.family<bool, List<String>>((ref, permissions) {
  final authState = ref.watch(authProvider);
  final user = authState.user;

  // L'administrateur a toujours toutes les permissions
  if (user != null && user.role == UserRole.admin) {
    return true;
  }

  final userPermissions = ref.watch(userPermissionsProvider);
  return permissions.any((p) => userPermissions.contains(p));
});

// Provider pour vérifier si l'utilisateur a toutes les permissions spécifiées
final hasAllPermissionsProvider =
    Provider.family<bool, List<String>>((ref, permissions) {
  final authState = ref.watch(authProvider);
  final user = authState.user;

  // L'administrateur a toujours toutes les permissions
  if (user != null && user.role == UserRole.admin) {
    return true;
  }

  final userPermissions = ref.watch(userPermissionsProvider);
  return permissions.every((p) => userPermissions.contains(p));
});
