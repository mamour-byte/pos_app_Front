import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState.initial());

  Future<void> login({required String email, required String password}) async {
    print('[DEBUG] AuthNotifier.login: Called with email=$email');
    state = const AuthState.loading();
    print('[DEBUG] AuthNotifier.login: Set state to loading');
    final result = await _repository.login(email: email, password: password);
    print('[DEBUG] AuthNotifier.login: Repository login completed. isRight=${result.isRight}');
    result.fold(
      (failure) {
        print('[DEBUG] AuthNotifier.login: Folding Failure: message=${failure.message}');
        state = AuthState.error(failure.message);
      },
      (user) {
        print('[DEBUG] AuthNotifier.login: Folding Success: user=${user.email}');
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
}
