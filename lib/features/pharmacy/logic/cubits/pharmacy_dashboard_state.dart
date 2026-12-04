import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/features/customer/orders/data/models/order_display_helpers.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_dashboard_stats.dart';

enum PharmacyDashboardStatus { initial, loading, loaded, error }

enum PharmacyWorkspaceTab { incomingOrders, inventory }

enum PharmacyIncomingFilter {
  all('الكل'),
  pending('بانتظار الموافقة'),
  accepted('مقبول'),
  preparing('قيد التحضير'),
  ready('جاهز للتوصيل');

  final String arabicLabel;
  const PharmacyIncomingFilter(this.arabicLabel);
}

enum PharmacyHistoryFilter {
  all('الكل'),
  completed('مكتملة'),
  rejected('مرفوضة'),
  cancelled('ملغاة');

  final String arabicLabel;
  const PharmacyHistoryFilter(this.arabicLabel);
}

enum PharmacyInventoryFilter {
  all('الكل'),
  inStock('متوفر'),
  lowStock('نواقص'),
  outOfStock('نفد المخزون'),
  hidden('مخفي');

  final String arabicLabel;
  const PharmacyInventoryFilter(this.arabicLabel);
}

class PharmacyDashboardState {
  final PharmacyDashboardStatus status;
  final String? pharmacyId;
  final PharmacyDetailModel? pharmacy;
  final List<OrderModel> orders;
  final List<PharmacyInventoryItemModel> inventory;
  final PharmacyWorkspaceTab workspaceTab;
  final String ordersSearchQuery;
  final PharmacyIncomingFilter incomingFilter;
  final String historySearchQuery;
  final PharmacyHistoryFilter historyFilter;
  final String inventorySearchQuery;
  final PharmacyInventoryFilter inventoryFilter;
  final String inventoryCategory;
  final Set<String> processingOrderIds;
  final Set<String> processingInventoryIds;
  final bool isMutating;
  final String? errorMessage;
  final String? successMessage;

  const PharmacyDashboardState({
    this.status = PharmacyDashboardStatus.initial,
    this.pharmacyId,
    this.pharmacy,
    this.orders = const [],
    this.inventory = const [],
    this.workspaceTab = PharmacyWorkspaceTab.incomingOrders,
    this.ordersSearchQuery = '',
    this.incomingFilter = PharmacyIncomingFilter.all,
    this.historySearchQuery = '',
    this.historyFilter = PharmacyHistoryFilter.all,
    this.inventorySearchQuery = '',
    this.inventoryFilter = PharmacyInventoryFilter.all,
    this.inventoryCategory = 'الكل',
    this.processingOrderIds = const {},
    this.processingInventoryIds = const {},
    this.isMutating = false,
    this.errorMessage,
    this.successMessage,
  });

  PharmacyDashboardStats get stats =>
      PharmacyDashboardStats.fromData(orders: orders, inventory: inventory);

  List<OrderModel> get activeOrders =>
      orders.where((o) => !o.status.isFinal).toList(growable: false);

  List<OrderModel> get historicalOrders =>
      orders.where((o) => o.status.isFinal).toList(growable: false);

  List<OrderModel> get filteredIncomingOrders {
    final query = ordersSearchQuery.trim().toLowerCase();
    return activeOrders
        .where((order) {
          final matchesStatus = switch (incomingFilter) {
            PharmacyIncomingFilter.all => true,
            PharmacyIncomingFilter.pending =>
              order.status == OrderStatus.pending,
            PharmacyIncomingFilter.accepted =>
              order.status == OrderStatus.accepted,
            PharmacyIncomingFilter.preparing =>
              order.status == OrderStatus.preparing,
            PharmacyIncomingFilter.ready => order.status == OrderStatus.ready,
          };
          if (!matchesStatus) return false;
          if (query.isEmpty) return true;
          return _orderMatchesQuery(order, query);
        })
        .toList(growable: false);
  }

  List<OrderModel> get filteredHistoricalOrders {
    final query = historySearchQuery.trim().toLowerCase();
    return historicalOrders
        .where((order) {
          final matchesStatus = switch (historyFilter) {
            PharmacyHistoryFilter.all => true,
            PharmacyHistoryFilter.completed =>
              order.status == OrderStatus.completed,
            PharmacyHistoryFilter.rejected =>
              order.status == OrderStatus.rejected,
            PharmacyHistoryFilter.cancelled =>
              order.status == OrderStatus.cancelled,
          };
          if (!matchesStatus) return false;
          if (query.isEmpty) return true;
          return _orderMatchesQuery(order, query);
        })
        .toList(growable: false);
  }

  List<String> get inventoryCategories {
    final categories = <String>{'الكل'};
    for (final item in inventory) {
      final category = item.category.trim();
      if (category.isNotEmpty) categories.add(category);
    }
    return categories.toList(growable: false);
  }

  List<PharmacyInventoryItemModel> get filteredInventory {
    final query = inventorySearchQuery.trim().toLowerCase();
    return inventory
        .where((item) {
          if (inventoryCategory != 'الكل' &&
              item.category.trim() != inventoryCategory) {
            return false;
          }
          final available = item.availableQuantity;
          final matchesFilter = switch (inventoryFilter) {
            PharmacyInventoryFilter.all => true,
            PharmacyInventoryFilter.inStock =>
              item.isAvailable && available > 0,
            PharmacyInventoryFilter.lowStock =>
              available <= PharmacyDashboardStats.defaultLowStockThreshold ||
                  !item.isAvailable,
            PharmacyInventoryFilter.outOfStock =>
              available <= 0 || !item.isAvailable,
            PharmacyInventoryFilter.hidden => !item.publicVisible,
          };
          if (!matchesFilter) return false;
          if (query.isEmpty) return true;
          return item.name.toLowerCase().contains(query) ||
              item.genericName.toLowerCase().contains(query) ||
              item.category.toLowerCase().contains(query) ||
              item.description.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  /// Returns names of medicines in [order] that are currently low or out of
  /// stock in the pharmacy's live inventory.
  List<String> lowStockWarningsForOrder(OrderModel order) {
    final warnings = <String>[];
    for (final orderItem in order.items) {
      PharmacyInventoryItemModel? match;
      for (final inv in inventory) {
        if (inv.medicineId == orderItem.medicineId ||
            inv.name.trim().toLowerCase() ==
                orderItem.medicineName.trim().toLowerCase()) {
          match = inv;
          break;
        }
      }
      if (match != null &&
          (match.availableQuantity <=
                  PharmacyDashboardStats.defaultLowStockThreshold ||
              !match.isAvailable)) {
        warnings.add(orderItem.medicineName);
      }
    }
    return warnings;
  }

  bool _orderMatchesQuery(OrderModel order, String query) {
    final shortCode = OrderDisplayHelpers.shortOrderCode(order.id)
        .toLowerCase();
    final address = OrderDisplayHelpers.addressLine(order.deliveryAddress)
        .toLowerCase();
    final phone = OrderDisplayHelpers.addressPhone(order.deliveryAddress)
        .toLowerCase();
    final label = OrderDisplayHelpers.addressLabel(order.deliveryAddress)
        .toLowerCase();
    return order.id.toLowerCase().contains(query) ||
        shortCode.contains(query) ||
        address.contains(query) ||
        phone.contains(query) ||
        label.contains(query) ||
        order.items.any((i) => i.medicineName.toLowerCase().contains(query));
  }

  PharmacyDashboardState copyWith({
    PharmacyDashboardStatus? status,
    String? pharmacyId,
    bool clearPharmacyId = false,
    PharmacyDetailModel? pharmacy,
    bool clearPharmacy = false,
    List<OrderModel>? orders,
    List<PharmacyInventoryItemModel>? inventory,
    PharmacyWorkspaceTab? workspaceTab,
    String? ordersSearchQuery,
    PharmacyIncomingFilter? incomingFilter,
    String? historySearchQuery,
    PharmacyHistoryFilter? historyFilter,
    String? inventorySearchQuery,
    PharmacyInventoryFilter? inventoryFilter,
    String? inventoryCategory,
    Set<String>? processingOrderIds,
    Set<String>? processingInventoryIds,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return PharmacyDashboardState(
      status: status ?? this.status,
      pharmacyId: clearPharmacyId ? null : (pharmacyId ?? this.pharmacyId),
      pharmacy: clearPharmacy ? null : (pharmacy ?? this.pharmacy),
      orders: orders ?? this.orders,
      inventory: inventory ?? this.inventory,
      workspaceTab: workspaceTab ?? this.workspaceTab,
      ordersSearchQuery: ordersSearchQuery ?? this.ordersSearchQuery,
      incomingFilter: incomingFilter ?? this.incomingFilter,
      historySearchQuery: historySearchQuery ?? this.historySearchQuery,
      historyFilter: historyFilter ?? this.historyFilter,
      inventorySearchQuery: inventorySearchQuery ?? this.inventorySearchQuery,
      inventoryFilter: inventoryFilter ?? this.inventoryFilter,
      inventoryCategory: inventoryCategory ?? this.inventoryCategory,
      processingOrderIds: processingOrderIds ?? this.processingOrderIds,
      processingInventoryIds:
          processingInventoryIds ?? this.processingInventoryIds,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}
