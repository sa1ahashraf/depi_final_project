import '../models/pharmacy_review_model.dart';

abstract class PharmacyReviewRepository {
  Stream<List<PharmacyReviewModel>> watchReviews(String pharmacyId);

  Stream<bool> watchReviewForOrder({
    required String pharmacyId,
    required String orderId,
  });

  Future<void> submitReview({
    required String orderId,
    required int rating,
    required String comment,
  });
}
