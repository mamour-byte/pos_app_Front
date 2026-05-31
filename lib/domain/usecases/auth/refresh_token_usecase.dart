import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';

/// Use case pour rafraîchir le token d'authentification
/// Encapsule la logique métier pour le refresh token
class RefreshTokenUseCase {
  final AuthRepository _authRepository;

  RefreshTokenUseCase(this._authRepository);

  /// Exécute le use case de refresh token
  ///
  /// Retourne [String] nouveau token si succès
  /// Retourne [AuthFailure] si échec
  Future<Either<AuthFailure, String>> call() async {
    if (!await _authRepository.isLoggedIn()) {
      return Either.left(AuthFailure.unauthorized());
    }
    return _authRepository.refreshToken();
  }
}
