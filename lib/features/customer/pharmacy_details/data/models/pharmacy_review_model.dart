import 'package:cloud_firestore/cloud_firestore.dart';

class PharmacyReviewModel {
  final String id;
  final int rating;
  final String comment;
  final DateTime createdAt;

  const PharmacyReviewModel({
    required this.id,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory PharmacyReviewModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    final createdAt = map['createdAt'];
    if (createdAt is! Timestamp) {
      throw const FormatException('Review has no valid creation timestamp.');
    }
    return PharmacyReviewModel(
      id: documentId,
      rating: (map['rating'] as num).toInt(),
      comment: map['comment'] as String? ?? '',
      createdAt: createdAt.toDate(),
    );
  }
}
