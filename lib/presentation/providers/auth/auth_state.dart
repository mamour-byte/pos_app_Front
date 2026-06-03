import '../../../domain/entities/user.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
  otpSent,
  otpVerified,
  pinReset,
}

class AuthState {
  final AuthStatus status;
  final User? user;
  final String? error;
  final Map<String, dynamic>? otpData;
  final String? otpToken;
  final String? pinResetMessage;

  const AuthState._({
    required this.status,
    this.user,
    this.error,
    this.otpData,
    this.otpToken,
    this.pinResetMessage,
  });

  const AuthState.initial() : this._(status: AuthStatus.initial);
  const AuthState.loading() : this._(status: AuthStatus.loading);
  const AuthState.authenticated(User user)
    : this._(status: AuthStatus.authenticated, user: user);
  const AuthState.unauthenticated()
    : this._(status: AuthStatus.unauthenticated);
  const AuthState.error(String message)
    : this._(status: AuthStatus.error, error: message);
  const AuthState.otpSent(Map<String, dynamic> data)
    : this._(status: AuthStatus.otpSent, otpData: data);
  const AuthState.otpVerified(String token)
    : this._(status: AuthStatus.otpVerified, otpToken: token);
  const AuthState.pinReset(String message)
    : this._(status: AuthStatus.pinReset, pinResetMessage: message);

  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isOtpSent => status == AuthStatus.otpSent;
  bool get isOtpVerified => status == AuthStatus.otpVerified;
  bool get isPinReset => status == AuthStatus.pinReset;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthState &&
          other.status == status &&
          other.user == user &&
          other.error == error &&
          other.otpData == otpData &&
          other.otpToken == otpToken &&
          other.pinResetMessage == pinResetMessage;

  @override
  int get hashCode =>
      status.hashCode ^
      user.hashCode ^
      error.hashCode ^
      otpData.hashCode ^
      otpToken.hashCode ^
      pinResetMessage.hashCode;
}
