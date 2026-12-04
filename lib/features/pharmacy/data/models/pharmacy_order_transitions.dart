import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';

/// Enforces valid order status transitions and rejection guards for pharmacies.
abstract final class PharmacyOrderTransitions {
  static const Map<OrderStatus, List<OrderStatus>> _allowedTransitions = {
    OrderStatus.pending: [OrderStatus.accepted, OrderStatus.rejected],
    OrderStatus.accepted: [OrderStatus.preparing],
    OrderStatus.preparing: [OrderStatus.ready],
    OrderStatus.ready: [OrderStatus.completed],
    OrderStatus.rejected: [],
    OrderStatus.completed: [],
    OrderStatus.cancelled: [],
  };

  static List<OrderStatus> allowedNextStatuses(OrderStatus current) =>
      _allowedTransitions[current] ?? const [];

  static bool canTransition(OrderStatus from, OrderStatus to) =>
      allowedNextStatuses(from).contains(to);

  static OrderStatus? primaryNextStatus(OrderStatus current) =>
      switch (current) {
        OrderStatus.pending => OrderStatus.accepted,
        OrderStatus.accepted => OrderStatus.preparing,
        OrderStatus.preparing => OrderStatus.ready,
        OrderStatus.ready => OrderStatus.completed,
        OrderStatus.rejected ||
        OrderStatus.completed ||
        OrderStatus.cancelled => null,
      };

  static String? primaryActionLabel(OrderStatus current) => switch (current) {
    OrderStatus.pending => 'قبول الطلب',
    OrderStatus.accepted => 'بدء التحضير',
    OrderStatus.preparing => 'تأكيد خروج الأوردر',
    OrderStatus.ready => 'تأكيد التسليم',
    OrderStatus.rejected ||
    OrderStatus.completed ||
    OrderStatus.cancelled => null,
  };

  /// Online Paymob-paid orders cannot be automatically refunded when rejected
  /// by a pharmacy because Cloud Functions only authorize customer-initiated
  /// pending refunds.
  static String? rejectionBlockedReason(OrderModel order) {
    if (order.status != OrderStatus.pending) {
      return 'يمكن رفض الطلبات التي مازالت بانتظار الموافقة فقط.';
    }
    if (order.isPaid && order.paymentMethod != 'cash_on_delivery') {
      return 'لا يمكن رفض طلب مدفوع إلكترونياً تلقائياً؛ استرداد Paymob يتطلب تدخل العميل أو الدعم.';
    }
    return null;
  }

  static bool canReject(OrderModel order) =>
      rejectionBlockedReason(order) == null;
}
