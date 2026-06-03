import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../core/security/token_manager.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../services/auth_storage.dart';
import '../../datasources/auth/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;

  AuthRepositoryImpl(this._remote);

  @override
  Future<Either<AuthFailure, User>> login({
    required String email,
    required String password,
  }) async {
    print('[DEBUG] AuthRepositoryImpl.login: Called');
    try {
      print('[DEBUG] AuthRepositoryImpl.login: Calling _remote.login');
      final result = await _remote.login(email: email, password: password);
      print(
        '[DEBUG] AuthRepositoryImpl.login: _remote.login returned successfully. Saving tokens...',
      );

      await TokenManager.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      print(
        '[DEBUG] AuthRepositoryImpl.login: TokenManager.saveTokens completed successfully',
      );

      final entity = result.user.toEntity();
      print(
        '[DEBUG] AuthRepositoryImpl.login: Converted UserModel to User entity: ${entity.email}',
      );
      return Either.right(entity);
    } on AuthException catch (e) {
      print('[DEBUG] AuthRepositoryImpl.login: AuthException caught: $e');
      return Either.left(AuthFailure.invalidCredentials());
    } on NetworkException catch (e) {
      print('[DEBUG] AuthRepositoryImpl.login: NetworkException caught: $e');
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      print('[DEBUG] AuthRepositoryImpl.login: Unknown exception caught: $e');
      return Either.left(AuthFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> register({
    required String name,
    required String email,
    required String password,
    required String companyName,
    required String companyEmail,
    required String companyAddress,
    required String companyPhone,
    required bool acceptedTerms,
  }) async {
    try {
      final result = await _remote.register(
        name: name,
        email: email,
        password: password,
        companyName: companyName,
        companyEmail: companyEmail,
        companyAddress: companyAddress,
        companyPhone: companyPhone,
        acceptedTerms: acceptedTerms,
      );
      await TokenManager.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      return Either.right(result.user.toEntity());
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<AuthFailure, void>> logout() async {
    try {
      final refreshToken = await TokenManager.getRefreshToken();
      await _remote.logout(refreshToken: refreshToken);
    } catch (_) {
      // On nettoie localement même si l'appel réseau échoue
    } finally {
      await TokenManager.clearAll();
      await AuthStorage.clearSession(); // nettoie aussi le cache HTTP
    }
    return Either.right(null);
  }

  @override
  Future<Either<AuthFailure, User>> getCurrentUser() async {
    try {
      final model = await _remote.getMe();
      return Either.right(model.toEntity());
    } on AuthException {
      return Either.left(AuthFailure.unauthorized());
    } on NetworkException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(AuthFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> updateProfile({
    required String userId,
    String? name,
    String? email,
    String? password,
  }) async {
    try {
      final model = await _remote.updateProfile(
        name: name,
        email: email,
        password: password,
      );
      return Either.right(model.toEntity());
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<AuthFailure, String>> refreshToken() async {
    try {
      final storedRefresh = await TokenManager.getRefreshToken();
      if (storedRefresh == null) return Either.left(AuthFailure.tokenExpired());
      final newToken = await _remote.refreshToken(storedRefresh);
      await TokenManager.updateAccessToken(newToken);
      return Either.right(newToken);
    } on AuthException {
      return Either.left(AuthFailure.tokenExpired());
    } catch (e) {
      return Either.left(AuthFailure('Erreur refresh token: $e'));
    }
  }

  @override
  Future<bool> isLoggedIn() => TokenManager.hasSession();

  // ── Phone Auth (OTP + PIN) ────────────────────────────────────────────────────

  @override
  Future<Either<Failure, Map<String, dynamic>>> requestOtp({
    required String phoneNumber,
    required String purpose,
  }) async {
    try {
      final result = await _remote.requestOtp(
        phoneNumber: phoneNumber,
        purpose: purpose,
      );
      return Either.right(result);
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, String>> verifyOtp({
    required String phoneNumber,
    required String purpose,
    required String code,
  }) async {
    try {
      final otpToken = await _remote.verifyOtp(
        phoneNumber: phoneNumber,
        purpose: purpose,
        code: code,
      );
      return Either.right(otpToken);
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> registerWithPhone({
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
    try {
      final result = await _remote.registerWithPhone(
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
      await TokenManager.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      return Either.right(result.user.toEntity());
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> loginWithPin({
    required String phoneNumber,
    required String pin,
  }) async {
    try {
      final result = await _remote.loginWithPin(
        phoneNumber: phoneNumber,
        pin: pin,
      );
      await TokenManager.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      return Either.right(result.user.toEntity());
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> loginNewDevice({
    required String phoneNumber,
    required String otpToken,
    required String pin,
  }) async {
    try {
      final result = await _remote.loginNewDevice(
        phoneNumber: phoneNumber,
        otpToken: otpToken,
        pin: pin,
      );
      await TokenManager.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      return Either.right(result.user.toEntity());
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, String>> resetPin({
    required String phoneNumber,
    required String otpToken,
    required String pin,
  }) async {
    try {
      final message = await _remote.resetPin(
        phoneNumber: phoneNumber,
        otpToken: otpToken,
        pin: pin,
      );
      return Either.right(message);
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> updateBiometric({required bool enabled}) async {
    try {
      final model = await _remote.updateBiometric(enabled: enabled);
      return Either.right(model.toEntity());
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('Erreur inattendue: $e'));
    }
  }
}
