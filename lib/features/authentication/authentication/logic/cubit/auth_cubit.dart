import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/authentication/authentication/data/auth_error_mapper.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/pharmacy_approval_info.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/register_pharmacy_params.dart';
import 'package:depi_final_project/features/authentication/authentication/data/repositories/auth_repository.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required this.repository}) : super(const AuthState());

  final AuthRepository repository;

  String? get currentEmail => state.user?.email ?? repository.currentEmail;

  String? get currentUserId => state.user?.id ?? repository.currentUserId;

  String? get currentUserName =>
      state.user?.name ?? repository.currentDisplayName;

  String? get currentUserPhone => state.user?.phone;

  UserRole? get currentUserRole => state.user?.role;

  UserModel? get currentUser => state.user ?? repository.currentUser;

  bool get isAuthenticated =>
      currentUserId != null && currentUserId!.isNotEmpty;

  // ─────────── Session (used by the splash screen) ───────────

  Future<AuthDestination> checkSession() async {
    try {
      final destination = await repository.resolveSession();
      if (destination == AuthDestination.unauthenticated) {
        emit(const AuthState());
      } else {
        emit(
          AuthState(
            status: AuthStatus.success,
            destination: destination,
            user: repository.currentUser,
          ),
        );
      }
      return destination;
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          user: state.user,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
      rethrow;
    }
  }

  Future<void> refreshCurrentUserProfile() async {
    final user = await repository.fetchCurrentUserProfile();
    if (user != null) {
      emit(state.copyWith(user: user, destination: state.destination));
    }
  }

  // ─────────── Sign in / Register ───────────

  Future<void> signIn({required String email, required String password}) {
    return _run(() => repository.signIn(email: email, password: password));
  }

  Future<void> registerCustomer({
    required String email,
    required String phone,
    required String password,
  }) {
    return _run(
      () => repository.registerCustomer(
        email: email,
        phone: phone,
        password: password,
      ),
    );
  }

  Future<void> registerPharmacy(RegisterPharmacyParams params) {
    return _run(() => repository.registerPharmacy(params));
  }

  // ─────────── Email verification ───────────

  Future<void> resendVerificationEmail() async {
    try {
      await repository.sendEmailVerification();
      emit(
        AuthState(
          status: AuthStatus.initial,
          user: repository.currentUser,
          info: AuthInfo.verificationSent,
        ),
      );
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          user: state.user,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
    }
  }

  /// [silent] is used by the auto-polling timer so the UI doesn't flicker.
  Future<void> checkEmailVerified({bool silent = false}) async {
    if (!silent) {
      emit(AuthState(status: AuthStatus.loading, user: state.user));
    }
    try {
      final verified = await repository.reloadAndCheckEmailVerified();
      if (!verified) {
        if (!silent) {
          emit(
            AuthState(
              status: AuthStatus.failure,
              user: state.user,
              errorMessage: 'لم يتم توثيق البريد بعد، افتح الرابط في رسالتنا ثم حاول مرة أخرى',
            ),
          );
        }
        return;
      }
      final destination = await repository.resolveSession();
      emit(
        AuthState(
          status: AuthStatus.success,
          destination: destination,
          user: repository.currentUser,
          info: AuthInfo.emailVerified,
        ),
      );
    } catch (e) {
      if (!silent) {
        emit(
          AuthState(
            status: AuthStatus.failure,
            user: state.user,
            errorMessage: AuthErrorMapper.map(e),
          ),
        );
      }
    }
  }

  // ─────────── Password reset ───────────

  Future<void> sendPasswordReset(String email) async {
    emit(AuthState(status: AuthStatus.loading, user: state.user));
    try {
      await repository.sendPasswordResetEmail(email);
      emit(
        AuthState(
          status: AuthStatus.success,
          user: state.user,
          info: AuthInfo.passwordResetSent,
        ),
      );
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          user: state.user,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
    }
  }

  // ─────────── Pharmacy approval ───────────

  /// Re-checks approval directly without reloading the Firebase Auth session.
  Future<PharmacyApprovalInfo?> refreshPharmacyApproval() async {
    final previousDestination = state.destination;
    emit(
      AuthState(
        status: AuthStatus.loading,
        destination: previousDestination,
        user: state.user,
      ),
    );
    try {
      final approval = await repository.fetchPharmacyApproval();
      final destination = switch (approval.status) {
        PharmacyStatus.pending => AuthDestination.pharmacyPending,
        PharmacyStatus.rejected => AuthDestination.pharmacyRejected,
        PharmacyStatus.approved when approval.isActive =>
          AuthDestination.pharmacyHome,
        PharmacyStatus.approved => throw const AuthFailure(
          'حساب الصيدلية غير مفعّل، تواصل مع الدعم',
        ),
      };
      emit(
        AuthState(
          status: AuthStatus.success,
          destination: destination,
          user: state.user ?? repository.currentUser,
        ),
      );
      return approval;
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          destination: previousDestination,
          user: state.user,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
      return null;
    }
  }

  Future<PharmacyApprovalInfo> fetchPharmacyApproval() =>
      repository.fetchPharmacyApproval();

  Future<void> signOut() async {
    await repository.signOut();
    emit(const AuthState());
  }

  // ─────────── Internal ───────────

  Future<void> _run(Future<AuthDestination> Function() action) async {
    emit(AuthState(status: AuthStatus.loading, user: state.user));
    try {
      final destination = await action();
      emit(
        AuthState(
          status: AuthStatus.success,
          destination: destination,
          user: repository.currentUser,
        ),
      );
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          user: state.user,
          errorMessage: AuthErrorMapper.map(e),
        ),
      );
    }
  }
}
