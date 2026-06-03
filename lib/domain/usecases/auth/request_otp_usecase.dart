import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/utils/validators.dart';

/// Use case pour demander un code OTP
class RequestOtpUseCase {
  final AuthRepository _authRepository;

  RequestOtpUseCase(this._authRepository);

  Future<Either<Failure, Map<String, dynamic>>> call({
    required String phoneNumber,
    required String purpose,
  }) async {
    // Validation du numéro de téléphone
    if (!Validators.isRequired(phoneNumber)) {
      return Either.left(ValidationFailure.requiredField('phoneNumber'));
    }

    // Validation du purpose
    if (!['register', 'login', 'reset_pin'].contains(purpose)) {
      return Either.left(ValidationFailure.invalidInput('purpose'));
    }

    return _authRepository.requestOtp(
      phoneNumber: phoneNumber,
      purpose: purpose,
    );
  }
}
