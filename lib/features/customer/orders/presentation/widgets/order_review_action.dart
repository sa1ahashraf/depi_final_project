import 'package:flutter/material.dart';
import 'package:depi_final_project/core/widgets/feedback/app_feedback.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/firebase_pharmacy_review_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_review_repository.dart';
import 'package:depi_final_project/l10n/generated/app_localizations.dart';

class OrderReviewAction extends StatefulWidget {
  final String pharmacyId;
  final String orderId;
  final PharmacyReviewRepository? repository;

  const OrderReviewAction({
    super.key,
    required this.pharmacyId,
    required this.orderId,
    this.repository,
  });

  @override
  State<OrderReviewAction> createState() => _OrderReviewActionState();
}

class _OrderReviewActionState extends State<OrderReviewAction> {
  late final PharmacyReviewRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? FirebasePharmacyReviewRepository();
  }

  Future<void> _openForm() async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _PharmacyReviewForm(repository: _repository, orderId: widget.orderId),
    );
    if (submitted == true && mounted) {
      AppFeedback.showSnackBar(
        context,
        AppLocalizations.of(context)!.reviewSubmitted,
        type: FeedbackType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StreamBuilder<bool>(
      stream: _repository.watchReviewForOrder(
        pharmacyId: widget.pharmacyId,
        orderId: widget.orderId,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            l10n.reviewsLoadFailed(snapshot.error.toString()),
            style: const TextStyle(color: Colors.red),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data == true) {
          return Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 8),
              Text(l10n.reviewAlreadySubmitted),
            ],
          );
        }
        return OutlinedButton.icon(
          onPressed: _openForm,
          icon: const Icon(Icons.star_outline_rounded),
          label: Text(l10n.ratePharmacy),
        );
      },
    );
  }
}

class _PharmacyReviewForm extends StatefulWidget {
  final PharmacyReviewRepository repository;
  final String orderId;

  const _PharmacyReviewForm({required this.repository, required this.orderId});

  @override
  State<_PharmacyReviewForm> createState() => _PharmacyReviewFormState();
}

class _PharmacyReviewFormState extends State<_PharmacyReviewForm> {
  final _commentController = TextEditingController();
  int _rating = 5;
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await widget.repository.submitReview(
        orderId: widget.orderId,
        rating: _rating,
        comment: _commentController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.ratePharmacy,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              children: List.generate(
                5,
                (index) => IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() => _rating = index + 1),
                  icon: Icon(
                    index < _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 32,
                  ),
                ),
              ),
            ),
            TextField(
              controller: _commentController,
              enabled: !_isSubmitting,
              maxLength: 1000,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: l10n.reviewCommentHint,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.submitReview),
            ),
          ],
        ),
      ),
    );
  }
}
