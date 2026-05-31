import '../../entities/user.dart';
import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/utils/validators.dart';

/// Use case pour la connexion utilisateur
/// Encapsule la logique métier pour l'authentification
class LoginUseCase {
  final AuthRepository _authRepository;

  LoginUseCase(this._authRepository);

  /// Exécute le use case de connexion
  ///
  /// [email] - Email de l'utilisateur
  /// [password] - Mot de passe de l'utilisateur
  ///
  /// Retourne [User] si succès
  /// Retourne [Failure] si échec
  Future<Either<Failure, User>> call({
    required String email,
    required String password,
  }) async {
    // Validation des entrées
    if (!Validators.isRequired(email)) {
      return Either.left(ValidationFailure.requiredField('email'));
    }

    if (!Validators.isRequired(password)) {
      return Either.left(ValidationFailure.requiredField('password'));
    }

    if (!Validators.isValidEmail(email)) {
      return Either.left(ValidationFailure.invalidInput('email'));
    }

    if (password.length < 6) {
      return Either.left(ValidationFailure.invalidInput('password'));
    }

    // Appel au repository
    return await _authRepository.login(email: email.trim(), password: password);
  }
}
