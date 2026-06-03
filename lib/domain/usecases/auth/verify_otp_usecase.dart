import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/utils/validators.dart';

/// Use case pour vérifier un code OTP
class VerifyOtpUseCase {
  final AuthRepository _authRepository;

  VerifyOtpUseCase(this._authRepository);

  Future<Either<Failure, String>> call({
    required String phoneNumber,
    required String purpose,
    required String code,
  }) async {
    // Validation des entrées
    if (!Validators.isRequired(phoneNumber)) {
      return Either.left(ValidationFailure.requiredField('phoneNumber'));
    }

    if (!Validators.isRequired(code)) {
      return Either.left(ValidationFailure.requiredField('code'));
    }

    if (code.length != 6) {
      return Either.left(ValidationFailure.invalidInput('code (6 chiffres requis)'));
    }

    // Validation du purpose
    if (!['register', 'login', 'reset_pin'].contains(purpose)) {
      return Either.left(ValidationFailure.invalidInput('purpose'));
    }

    return _authRepository.verifyOtp(
      phoneNumber: phoneNumber,
      purpose: purpose,
      code: code,
    );
  }
}
