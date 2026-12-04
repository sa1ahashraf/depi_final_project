import 'dart:async';

import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:depi_final_project/core/models/order_item_model.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_dashboard_stats.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_order_transitions.dart';
import 'package:depi_final_project/features/pharmacy/data/repositories/pharmacy_repository.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.now();

  OrderModel makeOrder({
    required String id,
    required OrderStatus status,
    String pharmacyId = 'pharm_1',
    String paymentMethod = 'cash_on_delivery',
    String paymentStatus = 'unpaid',
    String medicineId = 'med_1',
    String medicineName = 'Panadol Extra',
    double totalPrice = 91.0,
    DateTime? createdAt,
    String? rejectionReason,
  }) {
    return OrderModel(
      id: id,
      customerId: 'cust_1',
      pharmacyId: pharmacyId,
      items: [
        OrderItemModel(
          medicineId: medicineId,
          medicineName: medicineName,
          strength: '24 قرص',
          quantity: 1,
          unitPrice: totalPrice - 15.0,
          subtotal: totalPrice - 15.0,
        ),
      ],
      totalPrice: totalPrice,
      deliveryFee: 15.0,
      deliveryAddress: const {
        'label': 'المنزل',
        'address': 'شارع 9، المعادي',
        'phone': '01098765432',
      },
      status: status,
      rejectionReason: rejectionReason,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus,
      createdAt: createdAt ?? now,
      updatedAt: now,
    );
  }

  PharmacyInventoryItemModel makeInventory({
    required String id,
    required String medicineId,
    required String name,
    int quantity = 10,
    int reservedQuantity = 0,
    double price = 45.0,
    bool isAvailable = true,
    bool publicVisible = true,
    String category = 'مسكنات وحرارة',
  }) {
    return PharmacyInventoryItemModel(
      id: id,
      pharmacyId: 'pharm_1',
      medicineId: medicineId,
      name: name,
      genericName: 'Paracetamol',
      description: 'Pain reliever',
      category: category,
      price: price,
      priceVerified: true,
      quantity: quantity,
      reservedQuantity: reservedQuantity,
      stockVerified: true,
      unitDescription: '24 قرص',
      form: MedicineForm.tablet,
      isAvailable: isAvailable && quantity > reservedQuantity,
      publicVisible: publicVisible,
      updatedAt: now,
    );
  }

  group('PharmacyOrderTransitions', () {
    test('enforces valid order status lifecycle and rejects invalid jumps', () {
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.pending,
          OrderStatus.accepted,
        ),
        isTrue,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.pending,
          OrderStatus.rejected,
        ),
        isTrue,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.accepted,
          OrderStatus.preparing,
        ),
        isTrue,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.preparing,
          OrderStatus.ready,
        ),
        isTrue,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.ready,
          OrderStatus.completed,
        ),
        isTrue,
      );

      // Invalid transitions
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.pending,
          OrderStatus.completed,
        ),
        isFalse,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.completed,
          OrderStatus.pending,
        ),
        isFalse,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.rejected,
          OrderStatus.accepted,
        ),
        isFalse,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.cancelled,
          OrderStatus.preparing,
        ),
        isFalse,
      );
      expect(
        PharmacyOrderTransitions.canTransition(
          OrderStatus.ready,
          OrderStatus.accepted,
        ),
        isFalse,
      );
    });

    test(
      'blocks rejection on already-paid Paymob orders while allowing COD',
      () {
        final codPending = makeOrder(id: 'o1', status: OrderStatus.pending);
        final paymobPaidPending = makeOrder(
          id: 'o2',
          status: OrderStatus.pending,
          paymentMethod: 'paymob_card',
          paymentStatus: 'paid',
        );
        final acceptedCod = makeOrder(id: 'o3', status: OrderStatus.accepted);

        expect(PharmacyOrderTransitions.canReject(codPending), isTrue);
        expect(PharmacyOrderTransitions.canReject(paymobPaidPending), isFalse);
        expect(
          PharmacyOrderTransitions.rejectionBlockedReason(paymobPaidPending),
          isNotNull,
        );
        expect(PharmacyOrderTransitions.canReject(acceptedCod), isFalse);
      },
    );
  });

  group('PharmacyDashboardStats', () {
    test(
      'calculates today orders, awaiting dispatch, low stock, and revenue',
      () {
        final orders = [
          makeOrder(id: 'o1', status: OrderStatus.pending, totalPrice: 91),
          makeOrder(id: 'o2', status: OrderStatus.preparing, totalPrice: 65),
          makeOrder(id: 'o3', status: OrderStatus.completed, totalPrice: 120),
          makeOrder(
            id: 'o4',
            status: OrderStatus.rejected,
            totalPrice: 50,
            createdAt: now.subtract(const Duration(days: 2)),
          ),
        ];
        final inventory = [
          makeInventory(
            id: 'i1',
            medicineId: 'm1',
            name: 'Panadol',
            quantity: 20,
          ),
          makeInventory(
            id: 'i2',
            medicineId: 'm2',
            name: 'Antinal',
            quantity: 3,
          ),
          makeInventory(
            id: 'i3',
            medicineId: 'm3',
            name: 'Augmentin',
            quantity: 0,
          ),
        ];

        final stats = PharmacyDashboardStats.fromData(
          orders: orders,
          inventory: inventory,
          now: now,
        );

        expect(stats.todayOrdersCount, 3);
        expect(stats.awaitingDispatchCount, 2);
        expect(stats.pendingOrdersCount, 1);
        expect(stats.lowStockCount, 2);
        expect(stats.outOfStockCount, 1);
        expect(stats.completedOrdersCount, 1);
        expect(stats.totalInventoryCount, 3);
        expect(stats.todayRevenue, 276.0);
      },
    );
  });

  group('PharmacyDashboardCubit', () {
    test(
      'loads streams, filters orders/inventory, and clears on sign-out',
      () async {
        final repo = FakePharmacyRepository(
          pharmacy: PharmacyDetailModel(
            id: 'pharm_1',
            name: 'صيدلية النور',
            address: 'المعادي، القاهرة',
            approvalStatus: PharmacyStatus.approved,
            createdAt: now,
            updatedAt: now,
          ),
          orders: [
            makeOrder(
              id: 'ORD-4829',
              status: OrderStatus.pending,
              medicineId: 'm_low',
              medicineName: 'Antinal Capsules',
            ),
            makeOrder(
              id: 'ORD-4830',
              status: OrderStatus.ready,
              medicineId: 'm_ok',
              medicineName: 'Panadol Extra',
            ),
            makeOrder(
              id: 'ORD-4800',
              status: OrderStatus.completed,
              medicineId: 'm_ok',
              medicineName: 'Congestal',
            ),
          ],
          inventory: [
            makeInventory(
              id: 'inv_1',
              medicineId: 'm_low',
              name: 'Antinal Capsules',
              quantity: 3,
            ),
            makeInventory(
              id: 'inv_2',
              medicineId: 'm_ok',
              name: 'Panadol Extra',
              quantity: 25,
            ),
          ],
        );
        final cubit = PharmacyDashboardCubit(repository: repo);
        addTearDown(() async {
          await cubit.close();
          await repo.dispose();
        });

        await cubit.syncWithPharmacy('pharm_1');
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state.status, PharmacyDashboardStatus.loaded);
        expect(cubit.state.activeOrders.length, 2);
        expect(cubit.state.historicalOrders.length, 1);

        // Low-stock warning check for order containing Antinal Capsules
        final warnings = cubit.state.lowStockWarningsForOrder(
          cubit.state.activeOrders.first,
        );
        expect(warnings, ['Antinal Capsules']);

        // Filter incoming orders by status & search
        cubit.setIncomingFilter(PharmacyIncomingFilter.pending);
        expect(cubit.state.filteredIncomingOrders.length, 1);
        cubit.setIncomingFilter(PharmacyIncomingFilter.all);
        cubit.updateOrdersSearchQuery('4830');
        expect(cubit.state.filteredIncomingOrders.length, 1);
        expect(cubit.state.filteredIncomingOrders.first.id, 'ORD-4830');

        // Filter inventory by low stock
        cubit.openLowStockInventory();
        expect(cubit.state.workspaceTab, PharmacyWorkspaceTab.inventory);
        expect(cubit.state.filteredInventory.length, 1);
        expect(cubit.state.filteredInventory.first.name, 'Antinal Capsules');

        // Accept order
        final accepted = await cubit.updateOrderStatus(
          'ORD-4829',
          OrderStatus.accepted,
        );
        expect(accepted, isTrue);
        expect(
          cubit.state.orders.firstWhere((o) => o.id == 'ORD-4829').status,
          OrderStatus.accepted,
        );

        // Sign-out clears pharmacy data
        await cubit.syncWithPharmacy(null);
        expect(cubit.state.pharmacyId, isNull);
        expect(cubit.state.orders, isEmpty);
        expect(cubit.state.inventory, isEmpty);
      },
    );

    test(
      'validates inventory reservation constraints on update and delete',
      () async {
        final repo = FakePharmacyRepository(
          pharmacy: PharmacyDetailModel(
            id: 'pharm_1',
            name: 'صيدلية النور',
            address: 'المعادي',
            createdAt: now,
            updatedAt: now,
          ),
          orders: const [],
          inventory: [
            makeInventory(
              id: 'inv_reserved',
              medicineId: 'm_1',
              name: 'Cataflam 50 mg',
              quantity: 5,
              reservedQuantity: 3,
            ),
          ],
        );
        final cubit = PharmacyDashboardCubit(repository: repo);
        addTearDown(() async {
          await cubit.close();
          await repo.dispose();
        });

        await cubit.syncWithPharmacy('pharm_1');
        await Future<void>.delayed(Duration.zero);

        final reducedBelowReserved = await cubit.updateInventoryStockAndPrice(
          itemId: 'inv_reserved',
          price: 50,
          quantity: 2,
        );
        expect(reducedBelowReserved, isFalse);
        expect(cubit.state.errorMessage, contains('المحجوزة'));

        final deletedReserved = await cubit.deleteInventoryItem('inv_reserved');
        expect(deletedReserved, isFalse);
        expect(cubit.state.errorMessage, contains('محجوزة'));
      },
    );
  });
}

class FakePharmacyRepository implements PharmacyRepository {
  PharmacyDetailModel? pharmacy;
  final List<OrderModel> _orders;
  List<PharmacyInventoryItemModel> _inventory;

  final _profileController = StreamController<PharmacyDetailModel?>.broadcast();
  final _ordersController = StreamController<List<OrderModel>>.broadcast();
  final _inventoryController =
      StreamController<List<PharmacyInventoryItemModel>>.broadcast();

  FakePharmacyRepository({
    this.pharmacy,
    List<OrderModel> orders = const [],
    List<PharmacyInventoryItemModel> inventory = const [],
  }) : _orders = List.of(orders),
       _inventory = List.of(inventory);

  @override
  String? get currentPharmacyId => pharmacy?.id;

  @override
  Stream<PharmacyDetailModel?> watchPharmacyProfile(String pharmacyId) =>
      _withInitial(pharmacy, _profileController.stream);

  @override
  Stream<List<OrderModel>> watchPharmacyOrders(String pharmacyId) =>
      _withInitial(List.unmodifiable(_orders), _ordersController.stream);

  @override
  Stream<List<PharmacyInventoryItemModel>> watchPharmacyInventory(
    String pharmacyId,
  ) => _withInitial(
    List.unmodifiable(_inventory),
    _inventoryController.stream,
  );

  Stream<T> _withInitial<T>(T initial, Stream<T> updates) {
    return Stream<T>.multi((controller) {
      controller.add(initial);
      final sub = updates.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<void> updateOrderStatus({
    required String pharmacyId,
    required String orderId,
    required OrderStatus nextStatus,
    String? rejectionReason,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) throw const PharmacyRepositoryException('Order not found');
    final existing = _orders[idx];
    if (!PharmacyOrderTransitions.canTransition(existing.status, nextStatus)) {
      throw const PharmacyRepositoryException('Invalid transition');
    }
    _orders[idx] = OrderModel(
      id: existing.id,
      customerId: existing.customerId,
      pharmacyId: existing.pharmacyId,
      items: existing.items,
      totalPrice: existing.totalPrice,
      deliveryFee: existing.deliveryFee,
      deliveryAddress: existing.deliveryAddress,
      status: nextStatus,
      rejectionReason: rejectionReason ?? existing.rejectionReason,
      paymentMethod: existing.paymentMethod,
      paymentStatus: existing.paymentStatus,
      paymentTransactionId: existing.paymentTransactionId,
      paidAt: existing.paidAt,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
    );
    _ordersController.add(List.unmodifiable(_orders));
  }

  @override
  Future<void> addInventoryItem({
    required String pharmacyId,
    required PharmacyInventoryItemModel item,
  }) async {
    if (item.price <= 0) {
      throw const PharmacyRepositoryException('السعر يجب أن يكون أكبر من صفر');
    }
    final added = item.copyWith(
      id: 'inv_${_inventory.length + 1}',
      pharmacyId: pharmacyId,
    );
    _inventory = [..._inventory, added];
    _inventoryController.add(List.unmodifiable(_inventory));
  }

  @override
  Future<void> updateInventoryItem({
    required String pharmacyId,
    required PharmacyInventoryItemModel item,
  }) async {
    final idx = _inventory.indexWhere((i) => i.id == item.id);
    if (idx == -1) throw const PharmacyRepositoryException('Not found');
    final reserved = _inventory[idx].reservedQuantity;
    if (item.quantity < reserved) {
      throw PharmacyRepositoryException(
        'لا يمكن تقليل الكمية عن المحجوزة ($reserved)',
      );
    }
    _inventory[idx] = item.copyWith(reservedQuantity: reserved);
    _inventoryController.add(List.unmodifiable(_inventory));
  }

  @override
  Future<void> updateInventoryStockAndPrice({
    required String pharmacyId,
    required String itemId,
    required double price,
    required int quantity,
    bool? isAvailable,
    bool? publicVisible,
  }) async {
    final idx = _inventory.indexWhere((i) => i.id == itemId);
    if (idx == -1) throw const PharmacyRepositoryException('Not found');
    final existing = _inventory[idx];
    if (quantity < existing.reservedQuantity) {
      throw PharmacyRepositoryException(
        'لا يمكن تقليل الكمية عن الكمية المحجوزة (${existing.reservedQuantity})',
      );
    }
    _inventory[idx] = existing.copyWith(
      price: price,
      quantity: quantity,
      isAvailable:
          (isAvailable ?? existing.isAvailable) &&
          quantity > existing.reservedQuantity,
      publicVisible: publicVisible ?? existing.publicVisible,
    );
    _inventoryController.add(List.unmodifiable(_inventory));
  }

  @override
  Future<void> deleteInventoryItem({
    required String pharmacyId,
    required String itemId,
  }) async {
    final existing = _inventory.firstWhere(
      (i) => i.id == itemId,
      orElse: () => throw const PharmacyRepositoryException('Not found'),
    );
    if (existing.reservedQuantity > 0) {
      throw PharmacyRepositoryException(
        'لا يمكن حذف دواء عليه كمية محجوزة (${existing.reservedQuantity})',
      );
    }
    _inventory.removeWhere((i) => i.id == itemId);
    _inventoryController.add(List.unmodifiable(_inventory));
  }

  @override
  Future<void> updatePharmacyAvailability({
    required String pharmacyId,
    required bool isOpen,
  }) async {
    if (pharmacy != null) {
      pharmacy = pharmacy!.copyWith(isOpen: isOpen);
      _profileController.add(pharmacy);
    }
  }

  @override
  Future<void> updatePharmacyProfile({
    required String pharmacyId,
    required String name,
    required String phone,
    required String address,
    required String deliveryTime,
  }) async {
    if (pharmacy != null) {
      pharmacy = pharmacy!.copyWith(
        name: name,
        phone: phone,
        address: address,
        deliveryTime: deliveryTime,
      );
      _profileController.add(pharmacy);
    }
  }

  @override
  Future<List<PharmacyInventoryItemModel>> searchCatalogMedicines(
    String query, {
    required String pharmacyId,
  }) async {
    return const [];
  }

  Future<void> dispose() async {
    await _profileController.close();
    await _ordersController.close();
    await _inventoryController.close();
  }
}
