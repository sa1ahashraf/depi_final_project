import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/firestore_fields.dart';
import '../enums/order_status.dart';
import 'order_item_model.dart';

class OrderModel {
  final String id;
  final String customerId;
  final String pharmacyId;
  final List<OrderItemModel> items;
  final double totalPrice;
  final double deliveryFee;
  final Map<String, dynamic> deliveryAddress;
  final OrderStatus status;
  final String? rejectionReason;
  final String paymentMethod;
  final String paymentStatus;
  final String? paymentTransactionId;
  final DateTime? paidAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OrderModel({
    required this.id,
    required this.customerId,
    required this.pharmacyId,
    required this.items,
    required this.totalPrice,
    required this.deliveryFee,
    required this.deliveryAddress,
    required this.status,
    this.rejectionReason,
    this.paymentMethod = 'cash_on_delivery',
    this.paymentStatus = 'unpaid',
    this.paymentTransactionId,
    this.paidAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPaid => paymentStatus == 'paid';
  bool get isRefunded => paymentStatus == 'refunded';
  bool get isRefundPending => paymentStatus == 'refund_pending';

  String get paymentMethodLabel {
    switch (paymentMethod) {
      case 'paymob_card':
        return 'بطاقة بنكية (Paymob)';
      case 'paymob_wallet':
        return 'محفظة إلكترونية (Paymob)';
      case 'instapay':
        return 'إكسترا باي InstaPay';
      case 'vodafone_cash':
        return 'فودافون كاش';
      default:
        return 'دفع عند الاستلام';
    }
  }

  factory OrderModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    final rawPaidAt = map[FirestoreFields.paidAt];
    return OrderModel(
      id: documentId,
      customerId: map[FirestoreFields.customerId] as String,
      pharmacyId: map[FirestoreFields.pharmacyId] as String,
      items: (map[FirestoreFields.items] as List)
          .map(
            (item) =>
                OrderItemModel.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
      totalPrice: (map[FirestoreFields.totalPrice] as num).toDouble(),
      deliveryFee: (map[FirestoreFields.deliveryFee] as num).toDouble(),
      deliveryAddress: Map<String, dynamic>.from(
        map[FirestoreFields.deliveryAddress] as Map,
      ),
      status: OrderStatus.values.firstWhere(
        (e) => e.value == map[FirestoreFields.status],
      ),
      rejectionReason: map[FirestoreFields.rejectionReason] as String?,
      paymentMethod:
          map[FirestoreFields.paymentMethod] as String? ?? 'cash_on_delivery',
      paymentStatus: map[FirestoreFields.paymentStatus] as String? ?? 'unpaid',
      paymentTransactionId:
          map[FirestoreFields.paymentTransactionId] as String?,
      paidAt: rawPaidAt is Timestamp ? rawPaidAt.toDate() : null,
      createdAt: (map[FirestoreFields.createdAt] as Timestamp).toDate(),
      updatedAt: (map[FirestoreFields.updatedAt] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreFields.customerId: customerId,
      FirestoreFields.pharmacyId: pharmacyId,
      FirestoreFields.items: items.map((item) => item.toMap()).toList(),
      FirestoreFields.totalPrice: totalPrice,
      FirestoreFields.deliveryFee: deliveryFee,
      FirestoreFields.deliveryAddress: deliveryAddress,
      FirestoreFields.status: status.value,
      FirestoreFields.rejectionReason: rejectionReason,
      FirestoreFields.paymentMethod: paymentMethod,
      FirestoreFields.paymentStatus: paymentStatus,
      FirestoreFields.paymentTransactionId: paymentTransactionId,
      FirestoreFields.paidAt:
          paidAt != null ? Timestamp.fromDate(paidAt!) : null,
      FirestoreFields.createdAt: Timestamp.fromDate(createdAt),
      FirestoreFields.updatedAt: Timestamp.fromDate(updatedAt),
    };
  }
}
