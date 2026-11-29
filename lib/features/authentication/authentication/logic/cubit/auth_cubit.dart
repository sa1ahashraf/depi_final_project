import 'package:depi_final_project/features/authentication/authentication/data/auth_error_mapper.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/pharmacy_approval_info.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/register_pharmacy_params.dart';
import 'package:depi_final_project/features/authentication/authentication/data/repositories/auth_repository.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required AuthRepository repository})
    : _repository = repository,
      super(const AuthState());

  final AuthRepository _repository;

  String? get currentEmail => _repository.currentEmail;

  // ─────────── Session (used by the splash screen) ───────────

  Future<AuthDestination> checkSession() async {
    try {
      return await _repository.resolveSession();
    } catch (_) {
      // Any failure while restoring the session → send the user to login.
      return AuthDestination.unauthenticated;
    }
  }

  // ─────────── Sign in / Register ───────────

  Future<void> signIn({required String email, required String password}) {
    return _run(() => _repository.signIn(email: email, password: password));
  }

  Future<void> registerCustomer({
    required String email,
    required String phone,
    required String password,
  }) {
    return _run(
      () => _repository.registerCustomer(
        email: email,
        phone: phone,
        password: password,
      ),
    );
  }

  Future<void> registerPharmacy(RegisterPharmacyParams params) {
    return _run(() => _repository.registerPharmacy(params));
  }

  // ─────────── Email verification ───────────

  Future<void> resendVerificationEmail() async {
    try {
      await _repository.sendEmailVerification();
      emit(
        const AuthState(
          status: AuthStatus.initial,
          info: AuthInfo.verificationSent,
        ),
      );
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
    }
  }

  /// [silent] is used by the auto-polling timer so the UI doesn't flicker.
  Future<void> checkEmailVerified({bool silent = false}) async {
    if (!silent) emit(const AuthState(status: AuthStatus.loading));
    try {
      final verified = await _repository.reloadAndCheckEmailVerified();
      if (!verified) {
        if (!silent) {
          emit(
            const AuthState(
              status: AuthStatus.failure,
              errorMessage: 'لم يتم توثيق البريد بعد، افتح الرابط في رسالتنا ثم حاول مرة أخرى',
            ),
          );
        }
        return;
      }
      final destination = await _repository.resolveSession();
      emit(
        AuthState(
          status: AuthStatus.success,
          destination: destination,
          info: AuthInfo.emailVerified,
        ),
      );
    } catch (e) {
      if (!silent) {
        emit(
          AuthState(
            status: AuthStatus.failure,
            errorMessage: AuthErrorMapper.map(e),
          ),
        );
      }
    }
  }

  // ─────────── Password reset ───────────

  Future<void> sendPasswordReset(String email) async {
    emit(const AuthState(status: AuthStatus.loading));
    try {
      await _repository.sendPasswordResetEmail(email);
      emit(
        const AuthState(
          status: AuthStatus.success,
          info: AuthInfo.passwordResetSent,
        ),
      );
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
    }
  }

  // ─────────── Pharmacy approval ───────────

  /// Re-checks the approval status and moves on once the pharmacy is approved.
  Future<void> refreshPharmacyApproval() => _run(_repository.resolveSession);

  Future<PharmacyApprovalInfo> fetchPharmacyApproval() =>
      _repository.fetchPharmacyApproval();

  Future<void> signOut() async {
    await _repository.signOut();
    emit(const AuthState());
  }

  // ─────────── Internal ───────────

  Future<void> _run(Future<AuthDestination> Function() action) async {
    emit(const AuthState(status: AuthStatus.loading));
    try {
      final destination = await action();
      emit(AuthState(status: AuthStatus.success, destination: destination));
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
    }
  }
}
