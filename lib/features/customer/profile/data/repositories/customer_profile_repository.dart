import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/core/constants/firestore_fields.dart';
import 'package:depi_final_project/core/serivice/firebase_service.dart';
import 'package:depi_final_project/features/customer/profile/domain/models/customer_profile.dart';

class CustomerProfileException implements Exception {
  const CustomerProfileException(this.code);

  final String code;
}

class CustomerProfileRepository {
  CustomerProfileRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseService.auth,
      _firestore = firestore ?? FirebaseService.firestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<CustomerProfile> loadProfile() async {
    final user = _requireCurrentUser();
    final snapshot = await _firestore
        .collection(FirestoreCollections.users)
        .doc(user.uid)
        .get();
    final data = snapshot.data() ?? const <String, dynamic>{};
    final rawCreatedAt = data[FirestoreFields.createdAt];

    return CustomerProfile(
      uid: user.uid,
      name: _text(data[FirestoreFields.name], fallback: user.displayName),
      email: _text(
        user.email,
        fallback: data[FirestoreFields.email] is String
            ? data[FirestoreFields.email] as String
            : null,
      ),
      phone: _text(data[FirestoreFields.phone], fallback: user.phoneNumber),
      emailVerified: user.emailVerified,
      profileDocumentExists: snapshot.exists,
      photoUrl: _nullableText(
        data[FirestoreFields.photoUrl],
        fallback: user.photoURL,
      ),
      createdAt: rawCreatedAt is Timestamp
          ? rawCreatedAt.toDate()
          : user.metadata.creationTime,
    );
  }

  Future<CustomerProfile> updateProfile({
    required String uid,
    required String name,
    required String phone,
  }) async {
    final user = _requireCurrentUser(uid: uid);
    final normalizedName = name.trim();
    final normalizedPhone = phone.replaceAll(RegExp(r'[\s()-]'), '');

    if (normalizedName.isEmpty) {
      throw const CustomerProfileException('invalid-name');
    }
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalizedPhone)) {
      throw const CustomerProfileException('invalid-phone');
    }

    final profileRef = _firestore
        .collection(FirestoreCollections.users)
        .doc(user.uid);
    final profileSnapshot = await profileRef.get();
    if (!profileSnapshot.exists) {
      throw const CustomerProfileException('missing-profile');
    }

    await profileRef.update({
      FirestoreFields.name: normalizedName,
      FirestoreFields.phone: normalizedPhone,
      FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
    });
    await user.updateDisplayName(normalizedName);
    return loadProfile();
  }

  Future<void> changePassword({
    required String uid,
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _requireCurrentUser(uid: uid);
    final email = user.email;
    if (email == null || email.isEmpty) {
      throw const CustomerProfileException('password-provider-unavailable');
    }
    if (!user.providerData.any(
      (provider) => provider.providerId == 'password',
    )) {
      throw const CustomerProfileException('password-provider-unavailable');
    }
    if (newPassword.length < 6) {
      throw const CustomerProfileException('weak-password');
    }

    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: currentPassword),
    );
    await user.updatePassword(newPassword);
  }

  User _requireCurrentUser({String? uid}) {
    final user = _auth.currentUser;
    if (user == null || user.uid.isEmpty || (uid != null && user.uid != uid)) {
      throw const CustomerProfileException('unauthenticated');
    }
    return user;
  }

  String _text(Object? value, {String? fallback}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return fallback?.trim() ?? '';
  }

  String? _nullableText(Object? value, {String? fallback}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (fallback != null && fallback.trim().isNotEmpty) return fallback.trim();
    return null;
  }
}
