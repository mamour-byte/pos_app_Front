import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';

/// Use case pour la déconnexion utilisateur
/// Encapsule la logique métier pour la déconnexion
class LogoutUseCase {
  final AuthRepository _authRepository;

  LogoutUseCase(this._authRepository);

  /// Exécute le use case de déconnexion
  ///
  /// Retourne [void] si succès
  /// Retourne [AuthFailure] si échec
  Future<Either<AuthFailure, void>> call() async {
    // Appel au repository
    return await _authRepository.logout();
  }
}
