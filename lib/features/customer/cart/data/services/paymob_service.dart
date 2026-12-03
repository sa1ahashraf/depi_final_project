import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:depi_final_project/core/config/paymob_config.dart';
import 'package:url_launcher/url_launcher.dart';

class PaymobCheckoutSession {
  final String sessionId;
  final String checkoutUrl;
  final int amountCents;

  const PaymobCheckoutSession({
    required this.sessionId,
    required this.checkoutUrl,
    required this.amountCents,
  });
}

class PaymobServiceException implements Exception {
  final String message;

  const PaymobServiceException(this.message);

  @override
  String toString() => message;
}

class PaymobPaymentStatus {
  final String status;
  final List<String> orderIds;
  final String? transactionId;

  const PaymobPaymentStatus({
    required this.status,
    this.orderIds = const [],
    this.transactionId,
  });
}

class PaymobRefundResult {
  final bool success;
  final String message;

  const PaymobRefundResult({
    required this.success,
    required this.message,
  });
}

/// Client-side gateway facade. Private Paymob credentials remain in Functions.
class PaymobService {
  final FirebaseFunctions? _functionsOverride;
  final FirebaseFirestore? _firestoreOverride;

  PaymobService({
    FirebaseFunctions? functions,
    FirebaseFirestore? firestore,
  }) : _functionsOverride = functions,
       _firestoreOverride = firestore;

  FirebaseFunctions get _functions =>
      _functionsOverride ??
      FirebaseFunctions.instanceFor(region: PaymobConfig.functionsRegion);

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<PaymobCheckoutSession> createPaymentIntention({
    required String paymentMethodCode,
    required String customerPhone,
    required int expectedAmountCents,
    required List<Map<String, Object?>> items,
    required Map<String, Object?> deliveryAddress,
  }) async {
    late final HttpsCallableResult<Map<String, dynamic>> result;
    try {
      result = await _functions
          .httpsCallable('createPaymobIntention')
          .call<Map<String, dynamic>>({
            'paymentMethod': paymentMethodCode,
            'phone': customerPhone,
            'expectedAmountCents': expectedAmountCents,
            'items': items,
            'deliveryAddress': deliveryAddress,
          });
    } on FirebaseFunctionsException catch (error) {
      throw PaymobServiceException(_functionErrorMessage(error));
    }
    final data = result.data;
    final sessionId = data['sessionId'];
    final checkoutUrl = data['checkoutUrl'];
    final amountCents = data['amountCents'];
    if (sessionId is! String ||
        checkoutUrl is! String ||
        amountCents is! num) {
      throw const PaymobServiceException(
        'Paymob Functions returned an invalid checkout session.',
      );
    }
    return PaymobCheckoutSession(
      sessionId: sessionId,
      checkoutUrl: checkoutUrl,
      amountCents: amountCents.toInt(),
    );
  }

  String _functionErrorMessage(FirebaseFunctionsException error) {
    final message = error.message?.trim();
    if (message != null && message.isNotEmpty) return message;
    if (error.code == 'internal' || error.code == 'unavailable') {
      return 'خدمة الدفع على الخادم غير متاحة. تحقق من نشر Cloud Functions '
          'وإعدادها ثم أعد المحاولة.';
    }
    return 'تعذر بدء الدفع (${error.code}).';
  }

  Future<List<String>> createCashOnDeliveryOrders({
    required int expectedAmountCents,
    required List<Map<String, Object?>> items,
    required Map<String, Object?> deliveryAddress,
  }) async {
    late final HttpsCallableResult<Map<String, dynamic>> result;
    try {
      result = await _functions
          .httpsCallable('createCashOnDeliveryOrders')
          .call<Map<String, dynamic>>({
            'expectedAmountCents': expectedAmountCents,
            'items': items,
            'deliveryAddress': deliveryAddress,
          });
    } on FirebaseFunctionsException catch (error) {
      throw PaymobServiceException(_functionErrorMessage(error));
    }
    final orderIds = result.data['orderIds'];
    if (orderIds is! List) {
      throw const PaymobServiceException(
        'Order Functions returned an invalid response.',
      );
    }
    return orderIds.whereType<String>().toList(growable: false);
  }

  Stream<PaymobPaymentStatus> watchPaymentSession(String sessionId) {
    return _firestore
        .collection('paymentSessions')
        .doc(sessionId)
        .snapshots()
        .map((snapshot) {
          if (!snapshot.exists) {
            throw StateError('Payment session was not found.');
          }
          final data = snapshot.data()!;
          return PaymobPaymentStatus(
            status: data['status'] as String? ?? 'pending',
            orderIds: (data['orderIds'] as List<dynamic>?)
                    ?.whereType<String>()
                    .toList(growable: false) ??
                const [],
            transactionId: data['transactionId'] as String?,
          );
        });
  }

  Future<bool> openCheckout(String checkoutUrl) => launchUrl(
    Uri.parse(checkoutUrl),
    mode: LaunchMode.externalApplication,
  );

  Future<PaymobRefundResult> refundTransaction({
    required String transactionId,
    bool restoreInventory = false,
  }) async {
    final result = await _functions
        .httpsCallable('refundPaymobTransaction')
        .call<Map<String, dynamic>>({
          'transactionId': transactionId,
          'restoreInventory': restoreInventory,
        });
    return PaymobRefundResult(
      success: result.data['success'] == true,
      message: result.data['message'] as String? ?? 'تم إرسال طلب الاسترداد.',
    );
  }
}
