import '../../entities/user.dart';
import '../../repositories/auth_repository.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/utils/validators.dart';

class RegisterUseCase {
  final AuthRepository _authRepository;
  RegisterUseCase(this._authRepository);
  Future<Either<Failure, User>> call({
    required String name,
    required String email,
    required String password,
    required String companyName,
    required String companyEmail,
    required String companyAddress,
    required String companyPhone,
    required bool acceptedTerms,
  }) async {
    if (!Validators.isRequired(name)) return Either.left(ValidationFailure.requiredField('name'));
    if (!Validators.isRequired(email)) return Either.left(ValidationFailure.requiredField('email'));
    if (!Validators.isRequired(password)) return Either.left(ValidationFailure.requiredField('password'));
    if (!Validators.isRequired(companyName)) return Either.left(ValidationFailure.requiredField('companyName'));
    if (!Validators.isRequired(companyEmail)) return Either.left(ValidationFailure.requiredField('companyEmail'));
    if (!Validators.isValidEmail(email)) return Either.left(ValidationFailure.invalidInput('email'));
    if (!Validators.isValidEmail(companyEmail)) return Either.left(ValidationFailure.invalidInput('companyEmail'));
    if (password.length < 6) return Either.left(ValidationFailure.invalidInput('password (min 6 caractères)'));
    if (!acceptedTerms) return Either.left(ValidationFailure.invalidInput('acceptedTerms'));

    return _authRepository.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
      companyName: companyName.trim(),
      companyEmail: companyEmail.trim(),
      companyAddress: companyAddress.trim(),
      companyPhone: companyPhone.trim(),
      acceptedTerms: acceptedTerms,
    );
  }
}
