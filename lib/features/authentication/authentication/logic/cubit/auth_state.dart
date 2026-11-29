import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';

enum AuthStatus { initial, loading, success, failure }

/// One-shot actions the UI may want to react to (snack bars etc.).
enum AuthInfo { verificationSent, passwordResetSent, emailVerified }

class AuthState {
  final AuthStatus status;
  final AuthDestination? destination;
  final String? errorMessage;
  final AuthInfo? info;

  const AuthState({
    this.status = AuthStatus.initial,
    this.destination,
    this.errorMessage,
    this.info,
  });

  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    AuthDestination? destination,
    String? errorMessage,
    AuthInfo? info,
  }) {
    return AuthState(
      status: status ?? this.status,
      destination: destination,
      errorMessage: errorMessage,
      info: info,
    );
  }
}
