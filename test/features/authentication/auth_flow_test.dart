import 'package:depi_final_project/core/routing/app_router.dart';
import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/authentication/authentication/data/auth_error_mapper.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/pharmacy_approval_info.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/register_pharmacy_params.dart';
import 'package:depi_final_project/features/authentication/authentication/data/repositories/auth_repository.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_cubit.dart';
import 'package:depi_final_project/features/authentication/authentication/logic/cubit/auth_state.dart';
import 'package:depi_final_project/features/authentication/authentication/presentation/widgets/license_upload_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pharmacy license can be omitted during registration', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: LicenseUploadField(onChanged: (_) {}),
          ),
        ),
      ),
    );

    expect(formKey.currentState!.validate(), isTrue);
    expect(find.text('اختياري - PDF'), findsOneWidget);
  });

  group('AuthDestination routes', () {
    test('customer and approved pharmacy routes stay role-specific', () {
      expect(AuthDestination.customerHome.route, AppRoutes.customerHome);
      expect(AuthDestination.pharmacyHome.route, AppRoutes.pharmacyHome);
    });

    test('pending and rejected pharmacies use the approval screen', () {
      expect(AuthDestination.pharmacyPending.route, AppRoutes.pharmacyPending);
      expect(AuthDestination.pharmacyRejected.route, AppRoutes.pharmacyPending);
    });
  });

  test(
    'session resolution failure is surfaced instead of becoming signed out',
    () async {
      final repository = _FakeAuthRepository(
        resolve: () async => throw const AuthFailure(
          'تعذر الاتصال بالخادم، تحقق من الإنترنت ثم حاول مرة أخرى',
        ),
      );
      final cubit = AuthCubit(repository: repository);
      addTearDown(cubit.close);

      await expectLater(cubit.checkSession(), throwsA(isA<AuthFailure>()));

      expect(cubit.state.status, AuthStatus.failure);
      expect(cubit.state.destination, isNull);
      expect(cubit.state.errorMessage, contains('تعذر الاتصال'));
    },
  );

  test(
    'pending approval refresh does not reload the whole auth session',
    () async {
      final repository = _FakeAuthRepository(
        resolve: () async => throw StateError('Session reload should not run'),
      );
      final cubit = AuthCubit(repository: repository);
      addTearDown(cubit.close);

      final approval = await cubit.refreshPharmacyApproval();

      expect(approval?.status, PharmacyStatus.pending);
      expect(repository.resolveCalls, 0);
      expect(repository.approvalFetchCalls, 1);
      expect(cubit.state.status, AuthStatus.success);
      expect(cubit.state.destination, AuthDestination.pharmacyPending);
    },
  );

  test('approved active pharmacy refresh navigates to pharmacy home', () async {
    final repository = _FakeAuthRepository(
      resolve: () async => throw StateError('Session reload should not run'),
      approval: const PharmacyApprovalInfo(
        status: PharmacyStatus.approved,
        isActive: true,
      ),
    );
    final cubit = AuthCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.refreshPharmacyApproval();

    expect(cubit.state.status, AuthStatus.success);
    expect(cubit.state.destination, AuthDestination.pharmacyHome);
  });
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({required this.resolve, this.approval});

  final Future<AuthDestination> Function() resolve;
  final PharmacyApprovalInfo? approval;
  int resolveCalls = 0;
  int approvalFetchCalls = 0;

  @override
  String? get currentEmail => null;

  @override
  String? get currentDisplayName => null;

  @override
  String? get currentUserId => null;

  @override
  UserModel? get currentUser => null;

  @override
  Future<UserModel?> fetchCurrentUserProfile() async => null;

  @override
  Future<AuthDestination> resolveSession() {
    resolveCalls++;
    return resolve();
  }

  @override
  Future<AuthDestination> signIn({
    required String email,
    required String password,
  }) async => AuthDestination.unauthenticated;

  @override
  Future<AuthDestination> registerCustomer({
    required String email,
    required String phone,
    required String password,
  }) async => AuthDestination.unauthenticated;

  @override
  Future<AuthDestination> registerPharmacy(
    RegisterPharmacyParams params,
  ) async => AuthDestination.unauthenticated;

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<bool> reloadAndCheckEmailVerified() async => false;

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<PharmacyApprovalInfo> fetchPharmacyApproval() async {
    approvalFetchCalls++;
    return approval ??
        const PharmacyApprovalInfo(
          status: PharmacyStatus.pending,
          isActive: false,
        );
  }

  @override
  Future<void> signOut() async {}
}
