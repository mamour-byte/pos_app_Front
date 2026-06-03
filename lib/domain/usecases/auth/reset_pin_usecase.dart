import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/utils/validators.dart';

/// Use case pour réinitialiser le PIN oublié
class ResetPinUseCase {
  final AuthRepository _authRepository;

  ResetPinUseCase(this._authRepository);

  Future<Either<Failure, String>> call({
    required String phoneNumber,
    required String otpToken,
    required String pin,
  }) async {
    // Validation des entrées
    if (!Validators.isRequired(phoneNumber)) {
      return Either.left(ValidationFailure.requiredField('phoneNumber'));
    }

    if (!Validators.isRequired(otpToken)) {
      return Either.left(ValidationFailure.requiredField('otpToken'));
    }

    if (!Validators.isRequired(pin)) {
      return Either.left(ValidationFailure.requiredField('pin'));
    }

    // Validation du PIN (exactement 6 chiffres)
    if (pin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(pin)) {
      return Either.left(ValidationFailure.invalidInput('PIN (6 chiffres requis)'));
    }

    return _authRepository.resetPin(
      phoneNumber: phoneNumber,
      otpToken: otpToken,
      pin: pin,
    );
  }
}
