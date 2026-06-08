import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../../../domain/entities/user.dart';
import '../../../core/security/user_preferences.dart';
import '../../../core/security/auth_storage.dart';
import 'auth_state.dart';

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState.initial());

  Future<void> login({required String email, required String password}) async {
    print('[DEBUG] AuthNotifier.login: Called with email=$email');
    state = const AuthState.loading();
    print('[DEBUG] AuthNotifier.login: Set state to loading');
    final result = await _repository.login(email: email, password: password);
    print(
      '[DEBUG] AuthNotifier.login: Repository login completed. isRight=${result.isRight}',
    );
    result.fold(
      (failure) {
        print(
          '[DEBUG] AuthNotifier.login: Folding Failure: message=${failure.message}',
        );
        state = AuthState.error(failure.message);
      },
      (user) {
        print(
          '[DEBUG] AuthNotifier.login: Folding Success: user=${user.email}',
        );
        state = AuthState.authenticated(user);
      },
    );
    print('[DEBUG] AuthNotifier.login: Finished state update');
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String companyName,
    required String companyEmail,
    required String companyAddress,
    required String companyPhone,
    required bool acceptedTerms,
  }) async {
    state = const AuthState.loading();
    final result = await _repository.register(
      name: name,
      email: email,
      password: password,
      companyName: companyName,
      companyEmail: companyEmail,
      companyAddress: companyAddress,
      companyPhone: companyPhone,
      acceptedTerms: acceptedTerms,
    );
    result.fold(
      (failure) => state = AuthState.error(failure.message),
      (user) => state = AuthState.authenticated(user),
    );
  }

  Future<void> logout() async {
    await _repository.logout();
    // Nettoyer les infos utilisateur stockées localement
    await UserPreferences.clearUserInfo();
    state = const AuthState.unauthenticated();
  }

  Future<void> getCurrentUser() async {
    state = const AuthState.loading();
    final result = await _repository.getCurrentUser();
    result.fold(
      (failure) => state = const AuthState.unauthenticated(),
      (user) => state = AuthState.authenticated(user),
    );
  }

  Future<void> refreshToken() async {
    final result = await _repository.refreshToken();
    result.fold(
      (_) => state = const AuthState.unauthenticated(),
      (_) {}, // token rafraîchi silencieusement
    );
  }

  // ── Phone Auth (OTP + PIN) ───────────────────────────────────────────────────────

  Future<void> requestOtp({
    required String phoneNumber,
    required String purpose,
  }) async {
    state = const AuthState.loading();
    final result = await _repository.requestOtp(
      phoneNumber: phoneNumber,
      purpose: purpose,
    );
    result.fold(
      (failure) => state = AuthState.error(failure.message),
      (data) => state = AuthState.otpSent(data),
    );
  }

  Future<void> verifyOtp({
    required String phoneNumber,
    required String purpose,
    required String code,
  }) async {
    state = const AuthState.loading();
    final result = await _repository.verifyOtp(
      phoneNumber: phoneNumber,
      purpose: purpose,
      code: code,
    );
    result.fold(
      (failure) => state = AuthState.error(failure.message),
      (otpToken) => state = AuthState.otpVerified(otpToken),
    );
  }

  Future<void> registerWithPhone({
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
    state = const AuthState.loading();
    final result = await _repository.registerWithPhone(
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
    result.fold(
      (failure) => state = AuthState.error(failure.message),
      (user) => state = AuthState.authenticated(user),
    );
  }

  Future<void> loginWithPin({
    required String phoneNumber,
    required String pin,
  }) async {
    state = const AuthState.loading();
    final result = await _repository.loginWithPin(
      phoneNumber: phoneNumber,
      pin: pin,
    );
    result.fold(
      (failure) => state = AuthState.error(failure.message),
      (user) => state = AuthState.authenticated(user),
    );
  }

  Future<void> loginNewDevice({
    required String phoneNumber,
    required String otpToken,
    required String pin,
  }) async {
    state = const AuthState.loading();
    final result = await _repository.loginNewDevice(
      phoneNumber: phoneNumber,
      otpToken: otpToken,
      pin: pin,
    );
    result.fold(
      (failure) => state = AuthState.error(failure.message),
      (user) => state = AuthState.authenticated(user),
    );
  }

  Future<void> resetPin({
    required String phoneNumber,
    required String otpToken,
    required String pin,
  }) async {
    state = const AuthState.loading();
    final result = await _repository.resetPin(
      phoneNumber: phoneNumber,
      otpToken: otpToken,
      pin: pin,
    );
    result.fold(
      (failure) => state = AuthState.error(failure.message),
      (message) => state = AuthState.pinReset(message),
    );
  }

  Future<void> updateBiometric({required bool enabled}) async {
    final result = await _repository.updateBiometric(enabled: enabled);
    result.fold((failure) => state = AuthState.error(failure.message), (user) {
      // Mettre à jour l'utilisateur dans l'état actuel
      if (state.user != null) {
        state = AuthState.authenticated(user);
      }
    });
  }

  Future<void> loadUserFromStorage() async {
    final session = await AuthStorage.getStoredSession();
    if (session != null) {
      final userMap = session.user;
      final user = User(
        id: userMap['id']?.toString() ?? '',
        email: userMap['email']?.toString() ?? '',
        name: userMap['name']?.toString() ?? '',
        role: _parseRole(userMap['role']?.toString()),
        companyId: userMap['companyId']?.toString() ?? userMap['company']?['id']?.toString() ?? '',
        branchId: userMap['branchId']?.toString() ?? userMap['branch']?['id']?.toString(),
        phoneNumber: userMap['phoneNumber']?.toString() ?? userMap['phone']?.toString(),
        avatar: userMap['avatar']?.toString(),
      );
      state = AuthState.authenticated(user);
    }
  }

  UserRole _parseRole(String? role) {
    if (role == null) return UserRole.cashier;
    switch (role.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'manager':
        return UserRole.manager;
      default:
        return UserRole.cashier;
    }
  }
}
