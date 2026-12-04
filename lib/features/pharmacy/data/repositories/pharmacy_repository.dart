import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';

class PharmacyRepositoryException implements Exception {
  final String message;

  const PharmacyRepositoryException(this.message);

  @override
  String toString() => message;
}

abstract interface class PharmacyRepository {
  String? get currentPharmacyId;

  Stream<PharmacyDetailModel?> watchPharmacyProfile(String pharmacyId);

  Stream<List<OrderModel>> watchPharmacyOrders(String pharmacyId);

  Stream<List<PharmacyInventoryItemModel>> watchPharmacyInventory(
    String pharmacyId,
  );

  Future<void> updateOrderStatus({
    required String pharmacyId,
    required String orderId,
    required OrderStatus nextStatus,
    String? rejectionReason,
  });

  Future<void> addInventoryItem({
    required String pharmacyId,
    required PharmacyInventoryItemModel item,
  });

  Future<void> updateInventoryItem({
    required String pharmacyId,
    required PharmacyInventoryItemModel item,
  });

  Future<void> updateInventoryStockAndPrice({
    required String pharmacyId,
    required String itemId,
    required double price,
    required int quantity,
    bool? isAvailable,
    bool? publicVisible,
  });

  Future<void> deleteInventoryItem({
    required String pharmacyId,
    required String itemId,
  });

  Future<void> updatePharmacyAvailability({
    required String pharmacyId,
    required bool isOpen,
  });

  Future<void> updatePharmacyProfile({
    required String pharmacyId,
    required String name,
    required String phone,
    required String address,
    required String deliveryTime,
  });

  Future<List<PharmacyInventoryItemModel>> searchCatalogMedicines(
    String query, {
    required String pharmacyId,
  });
}
