import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';

enum AuthStatus { initial, loading, success, failure }

/// One-shot actions the UI may want to react to (snack bars etc.).
enum AuthInfo { verificationSent, passwordResetSent, emailVerified }

class AuthState {
  final AuthStatus status;
  final AuthDestination? destination;
  final UserModel? user;
  final String? errorMessage;
  final AuthInfo? info;

  const AuthState({
    this.status = AuthStatus.initial,
    this.destination,
    this.user,
    this.errorMessage,
    this.info,
  });

  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    AuthDestination? destination,
    UserModel? user,
    bool clearUser = false,
    String? errorMessage,
    AuthInfo? info,
  }) {
    return AuthState(
      status: status ?? this.status,
      destination: destination,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: errorMessage,
      info: info,
    );
  }
}
