import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';

/// Aggregated live operational metrics for a pharmacy dashboard.
class PharmacyDashboardStats {
  static const int defaultLowStockThreshold = 5;

  final int todayOrdersCount;
  final int awaitingDispatchCount;
  final int pendingOrdersCount;
  final int lowStockCount;
  final int outOfStockCount;
  final int totalInventoryCount;
  final int completedOrdersCount;
  final double todayRevenue;

  const PharmacyDashboardStats({
    this.todayOrdersCount = 0,
    this.awaitingDispatchCount = 0,
    this.pendingOrdersCount = 0,
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
    this.totalInventoryCount = 0,
    this.completedOrdersCount = 0,
    this.todayRevenue = 0,
  });

  factory PharmacyDashboardStats.fromData({
    required List<OrderModel> orders,
    required List<PharmacyInventoryItemModel> inventory,
    DateTime? now,
    int lowStockThreshold = defaultLowStockThreshold,
  }) {
    final reference = now ?? DateTime.now();
    bool isSameDay(DateTime date) =>
        date.year == reference.year &&
        date.month == reference.month &&
        date.day == reference.day;

    var todayOrders = 0;
    var awaitingDispatch = 0;
    var pendingOrders = 0;
    var completedOrders = 0;
    var todayRevenue = 0.0;

    for (final order in orders) {
      if (isSameDay(order.createdAt)) {
        todayOrders++;
        if (order.status != OrderStatus.rejected &&
            order.status != OrderStatus.cancelled) {
          todayRevenue += order.totalPrice;
        }
      }
      if (!order.status.isFinal) {
        awaitingDispatch++;
      }
      if (order.status == OrderStatus.pending) {
        pendingOrders++;
      }
      if (order.status == OrderStatus.completed) {
        completedOrders++;
      }
    }

    var lowStock = 0;
    var outOfStock = 0;
    for (final item in inventory) {
      final available = item.availableQuantity;
      if (available <= 0 || !item.isAvailable) {
        outOfStock++;
        lowStock++;
      } else if (available <= lowStockThreshold) {
        lowStock++;
      }
    }

    return PharmacyDashboardStats(
      todayOrdersCount: todayOrders,
      awaitingDispatchCount: awaitingDispatch,
      pendingOrdersCount: pendingOrders,
      lowStockCount: lowStock,
      outOfStockCount: outOfStock,
      totalInventoryCount: inventory.length,
      completedOrdersCount: completedOrders,
      todayRevenue: todayRevenue,
    );
  }
}
