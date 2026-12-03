import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/core/constants/firestore_fields.dart';
import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/core/utils/auth_validators.dart';
import 'package:depi_final_project/features/authentication/authentication/data/auth_error_mapper.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/auth_destination.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/pharmacy_approval_info.dart';
import 'package:depi_final_project/features/authentication/authentication/data/models/register_pharmacy_params.dart';
import 'package:depi_final_project/features/authentication/authentication/data/repositories/auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  UserModel? _cachedUser;

  static const int maxLicenseBytes = 10 * 1024 * 1024; // 10MB

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  String? get currentUserId => _auth.currentUser?.uid;

  @override
  String? get currentDisplayName =>
      _cachedUser?.name ?? _auth.currentUser?.displayName;

  @override
  UserModel? get currentUser => _cachedUser;

  @override
  Future<UserModel?> fetchCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      _cachedUser = null;
      return null;
    }
    if (_cachedUser != null && _cachedUser!.id == user.uid) {
      return _cachedUser;
    }
    try {
      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (data != null) {
        _cachedUser = _userModelFromDoc(user.uid, data);
        return _cachedUser;
      }
    } catch (_) {
      // Fallback to basic FirebaseAuth user metadata if offline
    }
    final fallbackEmail = user.email ?? '';
    _cachedUser = UserModel(
      id: user.uid,
      name: (user.displayName != null && user.displayName!.isNotEmpty)
          ? user.displayName!
          : _nameFromEmail(fallbackEmail),
      email: fallbackEmail,
      phone: user.phoneNumber ?? '',
      role: UserRole.customer,
      photoUrl: user.photoURL,
      isActive: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    return _cachedUser;
  }

  // ───────────────────────── Session ─────────────────────────

  @override
  Future<AuthDestination> resolveSession() async {
    final user = _auth.currentUser;
    if (user == null) return AuthDestination.unauthenticated;

    try {
      await user.reload();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'user-disabled' ||
          e.code == 'user-token-expired' ||
          e.code == 'invalid-user-token') {
        await _auth.signOut();
        return AuthDestination.unauthenticated;
      }
      if (e.code != 'network-request-failed') rethrow;
    }

    final fresh = _auth.currentUser;
    if (fresh == null) return AuthDestination.unauthenticated;
    return _destinationFor(fresh);
  }

  // ───────────────────────── Sign in ─────────────────────────

  @override
  Future<AuthDestination> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) throw const AuthFailure('تعذر تسجيل الدخول');
      return await _destinationFor(user);
    } catch (e) {
      throw AuthFailure(AuthErrorMapper.map(e));
    }
  }

  // ───────────────────────── Register: customer ─────────────────────────

  @override
  Future<AuthDestination> registerCustomer({
    required String email,
    required String phone,
    required String password,
  }) async {
    User? created;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      created = credential.user;
      if (created == null) throw const AuthFailure('تعذر إنشاء الحساب');

      final name = _nameFromEmail(email);
      await created.updateDisplayName(name);

      await _firestore
          .collection(FirestoreCollections.users)
          .doc(created.uid)
          .set(
            _userDoc(
              name: name,
              email: email.trim(),
              phone: AuthValidators.normalizePhone(phone),
              role: UserRole.customer,
            ),
          );

      await _trySendVerification(created);
      return AuthDestination.verifyEmail;
    } catch (e) {
      await _rollback(created);
      throw AuthFailure(AuthErrorMapper.map(e));
    }
  }

  // ───────────────────────── Register: pharmacy ─────────────────────────

  @override
  Future<AuthDestination> registerPharmacy(
    RegisterPharmacyParams params,
  ) async {
    final licenseBytes = params.licenseBytes;
    if (licenseBytes != null && licenseBytes.length > maxLicenseBytes) {
      throw const AuthFailure('حجم ملف الترخيص يجب ألا يتجاوز 10MB');
    }

    User? created;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: params.email.trim(),
        password: params.password,
      );
      created = credential.user;
      if (created == null) throw const AuthFailure('تعذر إنشاء الحساب');

      final uid = created.uid;
      final name = _nameFromEmail(params.email);
      final phone = AuthValidators.normalizePhone(params.phone);
      await created.updateDisplayName(name);

      String? licenseUrl;
      if (licenseBytes != null) {
        final ref = _storage.ref('pharmacy_licenses/$uid/license.pdf');
        await ref.putData(
          licenseBytes,
          SettableMetadata(contentType: 'application/pdf'),
        );
        licenseUrl = await ref.getDownloadURL();
      }

      // 1) users/{uid} + pharmacies/{uid} in a single batch.
      final batch = _firestore.batch();
      batch.set(
        _firestore.collection(FirestoreCollections.users).doc(uid),
        _userDoc(
          name: name,
          email: params.email.trim(),
          phone: phone,
          role: UserRole.pharmacy,
        ),
      );
      batch.set(
        _firestore.collection(FirestoreCollections.pharmacies).doc(uid),
        {
          FirestoreFields.ownerId: uid,
          FirestoreFields.name: name,
          FirestoreFields.phone: phone,
          FirestoreFields.email: params.email.trim(),
          FirestoreFields.address: params.address.trim(),
          FirestoreFields.location: {
            FirestoreFields.latitude: params.latitude,
            FirestoreFields.longitude: params.longitude,
          },
          FirestoreFields.imageUrl: null,
          FirestoreFields.licenseUrl: licenseUrl,
          FirestoreFields.approvalStatus: PharmacyStatus.pending.value,
          // Becomes true once the pharmacy is approved by the admin.
          FirestoreFields.isActive: false,
          FirestoreFields.createdAt: FieldValue.serverTimestamp(),
          FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
        },
      );
      await batch.commit();

      await _trySendVerification(created);
      return AuthDestination.verifyEmail;
    } catch (e) {
      await _rollback(created);
      throw AuthFailure(AuthErrorMapper.map(e));
    }
  }

  // ───────────────────────── Email verification ─────────────────────────

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure('انتهت الجلسة، سجّل الدخول مرة أخرى');
    }
    try {
      await user.sendEmailVerification();
    } catch (e) {
      throw AuthFailure(AuthErrorMapper.map(e));
    }
  }

  @override
  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    try {
      await user.reload();
    } catch (_) {
      return false;
    }
    return _auth.currentUser?.emailVerified ?? false;
  }

  // ───────────────────────── Password reset ─────────────────────────

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw AuthFailure(AuthErrorMapper.map(e));
    }
  }

  // ───────────────────────── Pharmacy approval ─────────────────────────

  @override
  Future<PharmacyApprovalInfo> fetchPharmacyApproval() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure('انتهت الجلسة، سجّل الدخول مرة أخرى');
    }
    try {
      return await _readApproval(user.uid).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw const AuthFailure(
          'استغرق تحميل حالة الطلب وقتًا طويلًا، تحقق من الإنترنت وحاول مرة أخرى',
        ),
      );
    } catch (e) {
      throw AuthFailure(AuthErrorMapper.map(e));
    }
  }

  @override
  Future<void> signOut() async {
    _cachedUser = null;
    await _auth.signOut();
  }

  // ───────────────────────── Helpers ─────────────────────────

  Future<AuthDestination> _destinationFor(User user) async {
    if (!user.emailVerified) return AuthDestination.verifyEmail;

    final userDoc = await _firestore
        .collection(FirestoreCollections.users)
        .doc(user.uid)
        .get();
    final data = userDoc.data();
    if (data == null) {
      _cachedUser = null;
      await _auth.signOut();
      throw const AuthFailure('بيانات الحساب غير موجودة، تواصل مع الدعم');
    }
    final isActive = data[FirestoreFields.isActive];
    if (isActive is! bool) {
      _cachedUser = null;
      await _auth.signOut();
      throw const AuthFailure('بيانات حالة الحساب غير مكتملة، تواصل مع الدعم');
    }
    if (!isActive) {
      _cachedUser = null;
      await _auth.signOut();
      throw const AuthFailure('هذا الحساب غير مفعّل، تواصل مع الدعم');
    }

    final role = data[FirestoreFields.role];
    if (role == UserRole.customer.value) {
      _cachedUser = _userModelFromDoc(user.uid, data);
      return AuthDestination.customerHome;
    }
    if (role == UserRole.pharmacy.value) {
      final approval = await _readApproval(user.uid);
      final destination = switch (approval.status) {
        PharmacyStatus.pending => AuthDestination.pharmacyPending,
        PharmacyStatus.rejected => AuthDestination.pharmacyRejected,
        PharmacyStatus.approved when approval.isActive =>
          AuthDestination.pharmacyHome,
        PharmacyStatus.approved => throw const AuthFailure(
          'حساب الصيدلية غير مفعّل، تواصل مع الدعم',
        ),
      };
      _cachedUser = _userModelFromDoc(user.uid, data);
      return destination;
    }
    _cachedUser = null;
    await _auth.signOut();
    throw const AuthFailure('نوع الحساب غير صالح، تواصل مع الدعم');
  }

  UserModel _userModelFromDoc(String uid, Map<String, dynamic> data) {
    final createdAt = data[FirestoreFields.createdAt];
    final updatedAt = data[FirestoreFields.updatedAt];
    final email = data[FirestoreFields.email] as String? ?? '';
    return UserModel(
      id: uid,
      name: data[FirestoreFields.name] as String? ?? _nameFromEmail(email),
      email: email,
      phone: data[FirestoreFields.phone] as String? ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.value == data[FirestoreFields.role],
        orElse: () => UserRole.customer,
      ),
      photoUrl: data[FirestoreFields.photoUrl] as String?,
      isActive: data[FirestoreFields.isActive] as bool? ?? true,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
      updatedAt: updatedAt is Timestamp ? updatedAt.toDate() : DateTime.now(),
    );
  }

  Future<PharmacyApprovalInfo> _readApproval(String uid) async {
    final doc = await _firestore
        .collection(FirestoreCollections.pharmacies)
        .doc(uid)
        .get();
    final data = doc.data();
    if (data == null) {
      throw const AuthFailure('لم يتم العثور على بيانات الصيدلية');
    }
    final statusValue = data[FirestoreFields.approvalStatus];
    final status = switch (statusValue) {
      'pending' => PharmacyStatus.pending,
      'approved' => PharmacyStatus.approved,
      'rejected' => PharmacyStatus.rejected,
      _ => throw const AuthFailure(
        'حالة اعتماد الصيدلية غير صالحة، تواصل مع الدعم',
      ),
    };
    final isActive = data[FirestoreFields.isActive];
    if (isActive is! bool) {
      throw const AuthFailure(
        'بيانات حالة الصيدلية غير مكتملة، تواصل مع الدعم',
      );
    }
    return PharmacyApprovalInfo(
      status: status,
      rejectionReason: data[FirestoreFields.rejectionReason] as String?,
      isActive: isActive,
    );
  }

  Map<String, dynamic> _userDoc({
    required String name,
    required String email,
    required String phone,
    required UserRole role,
  }) => {
    FirestoreFields.name: name,
    FirestoreFields.email: email,
    FirestoreFields.phone: phone,
    FirestoreFields.role: role.value,
    FirestoreFields.photoUrl: null,
    FirestoreFields.isActive: true,
    FirestoreFields.createdAt: FieldValue.serverTimestamp(),
    FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
  };

  Future<void> _trySendVerification(User user) async {
    try {
      await user.sendEmailVerification();
    } catch (_) {
      // The verification screen has a "resend" button, so don't fail sign-up.
    }
  }

  /// If anything fails after the Auth user was created, remove it so the
  /// person can retry with the same email.
  Future<void> _rollback(User? user) async {
    if (user == null) return;
    try {
      await user.delete();
    } catch (_) {
      await _auth.signOut();
    }
  }

  /// The screens have no "name" field, so a display name is derived from the
  /// email until a profile screen lets the user edit it.
  String _nameFromEmail(String email) => email.trim().split('@').first;
}
