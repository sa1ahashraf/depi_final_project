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
  final String pharmacyName;
  final bool needsPharmacyConfirmation;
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
    this.pharmacyName = '',
    this.needsPharmacyConfirmation = false,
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
        return 'بطاقة بنكية';
      case 'paymob_wallet':
        return 'محفظة إلكترونية';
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
    final createdAt = _dateTimeFromFirestore(map[FirestoreFields.createdAt]);
    final updatedAt = _dateTimeFromFirestore(map[FirestoreFields.updatedAt]);
    final timestampFallback = createdAt ?? updatedAt ?? DateTime.now();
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
      pharmacyName: map['pharmacyName'] as String? ?? '',
      needsPharmacyConfirmation:
          map[FirestoreFields.needsPharmacyConfirmation] as bool? ?? false,
      rejectionReason: map[FirestoreFields.rejectionReason] as String?,
      paymentMethod:
          map[FirestoreFields.paymentMethod] as String? ?? 'cash_on_delivery',
      paymentStatus: map[FirestoreFields.paymentStatus] as String? ?? 'unpaid',
      paymentTransactionId:
          map[FirestoreFields.paymentTransactionId] as String?,
      paidAt: rawPaidAt is Timestamp ? rawPaidAt.toDate() : null,
      createdAt: createdAt ?? timestampFallback,
      updatedAt: updatedAt ?? createdAt ?? timestampFallback,
    );
  }

  OrderModel copyWith({String? pharmacyName}) {
    return OrderModel(
      id: id,
      customerId: customerId,
      pharmacyId: pharmacyId,
      items: items,
      totalPrice: totalPrice,
      deliveryFee: deliveryFee,
      deliveryAddress: deliveryAddress,
      status: status,
      pharmacyName: pharmacyName ?? this.pharmacyName,
      needsPharmacyConfirmation: needsPharmacyConfirmation,
      rejectionReason: rejectionReason,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus,
      paymentTransactionId: paymentTransactionId,
      paidAt: paidAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static DateTime? _dateTimeFromFirestore(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    throw FormatException('Order timestamp has an invalid value: $value');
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
      FirestoreFields.needsPharmacyConfirmation: needsPharmacyConfirmation,
      FirestoreFields.rejectionReason: rejectionReason,
      FirestoreFields.paymentMethod: paymentMethod,
      FirestoreFields.paymentStatus: paymentStatus,
      FirestoreFields.paymentTransactionId: paymentTransactionId,
      FirestoreFields.paidAt: paidAt != null
          ? Timestamp.fromDate(paidAt!)
          : null,
      FirestoreFields.createdAt: Timestamp.fromDate(createdAt),
      FirestoreFields.updatedAt: Timestamp.fromDate(updatedAt),
    };
  }
}
