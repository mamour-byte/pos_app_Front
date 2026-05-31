import '../../entities/user.dart';
import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';

/// Use case pour récupérer l'utilisateur connecté
/// Encapsule la logique métier pour récupérer les infos utilisateur
class GetCurrentUserUseCase {
  final AuthRepository _authRepository;

  GetCurrentUserUseCase(this._authRepository);

  /// Exécute le use case pour récupérer l'utilisateur actuel
  ///
  /// Retourne [User] si succès
  /// Retourne [AuthFailure] si non connecté ou échec
  Future<Either<AuthFailure, User>> call() async {
    if (!await _authRepository.isLoggedIn()) {
      return Either.left(AuthFailure.unauthorized());
    }
    return _authRepository.getCurrentUser();
  }
}
