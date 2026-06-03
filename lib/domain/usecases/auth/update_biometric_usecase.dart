import '../../entities/user.dart';
import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';

/// Use case pour activer/désactiver la biométrie
class UpdateBiometricUseCase {
  final AuthRepository _authRepository;

  UpdateBiometricUseCase(this._authRepository);

  Future<Either<Failure, User>> call({
    required bool enabled,
  }) async {
    return _authRepository.updateBiometric(
      enabled: enabled,
    );
  }
}
