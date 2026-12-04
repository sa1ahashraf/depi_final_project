import 'package:flutter/material.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_review_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/firebase_pharmacy_review_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_review_repository.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class PharmacyReviewsSection extends StatelessWidget {
  final String pharmacyId;
  final double rating;
  final int reviewCount;
  final PharmacyReviewRepository? repository;

  const PharmacyReviewsSection({
    super.key,
    required this.pharmacyId,
    required this.rating,
    required this.reviewCount,
    this.repository,
  });

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reviews = (repository ?? FirebasePharmacyReviewRepository())
        .watchReviews(pharmacyId);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EDE9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.reviewsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (reviewCount > 0) ...[
                const Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
                const SizedBox(width: 4),
                Text(
                  '${rating.toStringAsFixed(1)} ($reviewCount)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<PharmacyReviewModel>>(
            stream: reviews,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  l10n.reviewsLoadFailed(snapshot.error.toString()),
                  style: const TextStyle(color: Colors.red),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final items = snapshot.data ?? const [];
              if (items.isEmpty) return Text(l10n.noReviews);
              return Column(
                children: [
                  for (final review in items) ...[
                    const Divider(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 18,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          review.rating.toString(),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        Text(
                          _formatDate(review.createdAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    if (review.comment.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(review.comment),
                      ),
                    ],
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
