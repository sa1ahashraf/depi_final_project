import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/pharmacy_review_model.dart';
import 'pharmacy_review_repository.dart';

class PharmacyReviewException implements Exception {
  final String message;

  const PharmacyReviewException(this.message);

  @override
  String toString() => message;
}

class FirebasePharmacyReviewRepository implements PharmacyReviewRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final FirebaseAuth? firebaseAuth;

  FirebasePharmacyReviewRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    this.firebaseAuth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');

  CollectionReference<Map<String, dynamic>> _reviews(String pharmacyId) =>
      _firestore.collection('pharmacies').doc(pharmacyId).collection('reviews');

  @override
  Stream<List<PharmacyReviewModel>> watchReviews(String pharmacyId) async* {
    try {
      await for (final snapshot in _reviews(
        pharmacyId,
      ).orderBy('createdAt', descending: true).limit(20).snapshots()) {
        yield snapshot.docs
            .map(
              (doc) =>
                  PharmacyReviewModel.fromMap(doc.data(), documentId: doc.id),
            )
            .toList(growable: false);
      }
    } on FirebaseException catch (error) {
      if (!_isExpectedSignOutPermissionDenied(error)) rethrow;
      yield const [];
    }
  }

  @override
  Stream<bool> watchReviewForOrder({
    required String pharmacyId,
    required String orderId,
  }) async* {
    try {
      await for (final snapshot in _reviews(
        pharmacyId,
      ).doc(orderId).snapshots()) {
        yield snapshot.exists;
      }
    } on FirebaseException catch (error) {
      if (!_isExpectedSignOutPermissionDenied(error)) rethrow;
      yield false;
    }
  }

  bool _isExpectedSignOutPermissionDenied(FirebaseException error) {
    if (error.code != 'permission-denied') return false;
    final auth = firebaseAuth ?? _tryGetFirebaseAuth();
    return auth != null && auth.currentUser == null;
  }

  FirebaseAuth? _tryGetFirebaseAuth() {
    try {
      return FirebaseAuth.instance;
    } on FirebaseException {
      return null;
    }
  }

  @override
  Future<void> submitReview({
    required String orderId,
    required int rating,
    required String comment,
  }) async {
    try {
      await _functions.httpsCallable('submitPharmacyReview').call<void>({
        'orderId': orderId,
        'rating': rating,
        'comment': comment,
      });
    } on FirebaseFunctionsException catch (error) {
      final message = error.message?.trim();
      throw PharmacyReviewException(
        message == null || message.isEmpty
            ? 'تعذر إرسال التقييم (${error.code}).'
            : message,
      );
    }
  }
}
