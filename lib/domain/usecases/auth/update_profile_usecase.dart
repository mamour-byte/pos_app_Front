import '../../entities/user.dart';
import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/utils/validators.dart';

/// Use case pour la mise à jour du profil utilisateur
/// Encapsule la logique métier pour la mise à jour
class UpdateProfileUseCase {
  final AuthRepository _authRepository;

  UpdateProfileUseCase(this._authRepository);

  /// Exécute le use case de mise à jour du profil
  ///
  /// [userId] - ID de l'utilisateur à mettre à jour
  /// [name] - Nouveau nom (optionnel)
  /// [email] - Nouvel email (optionnel)
  ///
  /// Retourne [User] mis à jour si succès
  /// Retourne [ValidationFailure] ou [AuthFailure] si échec
  Future<Either<Failure, User>> call({
    required String userId,
    String? name,
    String? email,
    String? password,
  }) async {
    if (!Validators.hasAtLeastOneField([name, email, password])) {
      return Either.left(
        ValidationFailure.invalidInput('Au moins un champ doit être fourni'),
      );
    }
    if (email != null && !Validators.isValidEmail(email)) {
      return Either.left(ValidationFailure.invalidInput('email'));
    }
    if (name != null && !Validators.isValidName(name)) {
      return Either.left(ValidationFailure.invalidInput('name'));
    }
    if (password != null && password.length < 6) {
      return Either.left(ValidationFailure.invalidInput('password (min 6 caractères)'));
    }
    return _authRepository.updateProfile(
      userId: userId,
      name: name?.trim(),
      email: email?.trim(),
      password: password,
    );
  }
}
