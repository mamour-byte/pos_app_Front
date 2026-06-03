import '../../entities/user.dart';
import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/utils/validators.dart';

/// Use case pour l'inscription avec téléphone + PIN
class RegisterWithPhoneUseCase {
  final AuthRepository _authRepository;

  RegisterWithPhoneUseCase(this._authRepository);

  Future<Either<Failure, User>> call({
    required String phoneNumber,
    required String otpToken,
    required String pin,
    required String name,
    required String companyName,
    required bool acceptedTerms,
    String? email,
    String? companyEmail,
    String? companyAddress,
    String? companyPhone,
    bool biometricEnabled = false,
  }) async {
    // Validation des champs requis
    if (!Validators.isRequired(phoneNumber)) {
      return Either.left(ValidationFailure.requiredField('phoneNumber'));
    }

    if (!Validators.isRequired(otpToken)) {
      return Either.left(ValidationFailure.requiredField('otpToken'));
    }

    if (!Validators.isRequired(pin)) {
      return Either.left(ValidationFailure.requiredField('pin'));
    }

    if (!Validators.isRequired(name)) {
      return Either.left(ValidationFailure.requiredField('name'));
    }

    if (!Validators.isRequired(companyName)) {
      return Either.left(ValidationFailure.requiredField('companyName'));
    }

    // Validation du PIN (exactement 6 chiffres)
    if (pin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(pin)) {
      return Either.left(ValidationFailure.invalidInput('PIN (6 chiffres requis)'));
    }

    // Validation de l'email si fourni
    if (email != null && !Validators.isValidEmail(email)) {
      return Either.left(ValidationFailure.invalidInput('email'));
    }

    if (companyEmail != null && !Validators.isValidEmail(companyEmail)) {
      return Either.left(ValidationFailure.invalidInput('companyEmail'));
    }

    // Validation des conditions
    if (!acceptedTerms) {
      return Either.left(ValidationFailure.invalidInput('acceptedTerms'));
    }

    return _authRepository.registerWithPhone(
      phoneNumber: phoneNumber,
      otpToken: otpToken,
      pin: pin,
      name: name,
      companyName: companyName,
      acceptedTerms: acceptedTerms,
      email: email,
      companyEmail: companyEmail,
      companyAddress: companyAddress,
      companyPhone: companyPhone,
      biometricEnabled: biometricEnabled,
    );
  }
}
