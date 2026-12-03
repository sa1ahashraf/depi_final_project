import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/pharmacy_approval_info.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/register_pharmacy_params.dart';

abstract class AuthRepository {
  /// Reads the current Firebase session (if any) and decides where to go.
  Future<AuthDestination> resolveSession();

  Future<AuthDestination> signIn({
    required String email,
    required String password,
  });

  Future<AuthDestination> registerCustomer({
    required String email,
    required String phone,
    required String password,
  });

  Future<AuthDestination> registerPharmacy(RegisterPharmacyParams params);

  Future<void> sendEmailVerification();

  /// Reloads the user from Firebase and returns true when the email is verified.
  Future<bool> reloadAndCheckEmailVerified();

  Future<void> sendPasswordResetEmail(String email);

  Future<PharmacyApprovalInfo> fetchPharmacyApproval();

  String? get currentEmail;

  String? get currentUserId;

  String? get currentDisplayName;

  UserModel? get currentUser;

  Future<UserModel?> fetchCurrentUserProfile();

  Future<void> signOut();
}
