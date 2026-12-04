import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:depi_final_project/core/models/address_model.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/features/customer/cart/data/models/cart_pharmacy_group.dart';
import 'package:depi_final_project/features/customer/cart/logic/cubits/customer_cart_cubit.dart';
import 'package:depi_final_project/features/customer/orders/data/repositories/customer_order_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/repositories/firebase_pharmacy_search_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/repositories/pharmacy_search_repository.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'customer_orders_state.dart';

class CustomerOrdersCubit extends Cubit<CustomerOrdersState> {
  final CustomerOrderRepository repository;
  final PharmacySearchRepository? pharmacySearchRepository;
  final MedicineApiService medicineApiService;
  StreamSubscription<List<OrderModel>>? _ordersSubscription;

  CustomerOrdersCubit({
    required this.repository,
    this.pharmacySearchRepository,
    MedicineApiService? medicineApiService,
  }) : medicineApiService = medicineApiService ?? MedicineApiService(),
       super(const CustomerOrdersState());

  Future<void> syncWithCustomer(String? customerId) async {
    repository.setAuthenticatedCustomerId(customerId);
    await _ordersSubscription?.cancel();
    _ordersSubscription = null;
    emit(
      const CustomerOrdersState().copyWith(
        clearSelectedAddress: true,
        clearError: true,
      ),
    );
    await loadInitialData();
  }

  Future<void> loadInitialData() async {
    emit(state.copyWith(status: CustomerOrdersStatus.loading, clearError: true));

    _ordersSubscription?.cancel();
    _ordersSubscription = repository.watchCustomerOrders().listen(
      (orders) {
        emit(
          state.copyWith(
            orders: orders,
            status: state.status == CustomerOrdersStatus.submitting
                ? CustomerOrdersStatus.submitting
                : CustomerOrdersStatus.loaded,
            clearError: true,
          ),
        );
      },
      onError: (dynamic error) {
        emit(
          state.copyWith(
            status: CustomerOrdersStatus.error,
            errorMessage: error.toString(),
          ),
        );
      },
    );

    try {
      final addresses = await repository.getSavedAddresses();
      AddressModel? defaultAddr;
      if (addresses.isNotEmpty) {
        defaultAddr = addresses.firstWhere(
          (a) => a.isDefault,
          orElse: () => addresses.first,
        );
      }
      emit(
        state.copyWith(
          savedAddresses: addresses,
          selectedAddress: state.selectedAddress ?? defaultAddr,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: CustomerOrdersStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  void setFilter(OrderHistoryFilter filter) {
    emit(state.copyWith(filter: filter));
  }

  void selectAddress(AddressModel address) {
    emit(state.copyWith(selectedAddress: address));
  }

  Future<AddressModel?> addOrUpdateAddress({
    required String label,
    required String addressLine,
    required String phone,
    double latitude = 29.9602,
    double longitude = 31.2569,
    bool makeDefault = true,
  }) async {
    final now = DateTime.now();
    final newAddress = AddressModel(
      id: '',
      userId: repository.currentCustomerId,
      label: label.trim(),
      address: addressLine.trim(),
      phone: phone.trim(),
      latitude: latitude,
      longitude: longitude,
      isDefault: makeDefault,
      createdAt: now,
      updatedAt: now,
    );

    try {
      final saved = await repository.saveAddress(newAddress);
      final refreshed = await repository.getSavedAddresses();
      emit(
        state.copyWith(
          savedAddresses: refreshed,
          selectedAddress: saved,
          clearError: true,
        ),
      );
      return saved;
    } catch (error) {
      emit(
        state.copyWith(
          status: CustomerOrdersStatus.error,
          errorMessage: error.toString(),
        ),
      );
      return null;
    }
  }

  Future<List<OrderModel>> placeOrdersFromCart({
    required CustomerCartCubit cartCubit,
    required List<CartPharmacyGroup> selectedGroups,
    double deliveryFeePerPharmacy = 15.0,
    String paymentMethod = 'cash_on_delivery',
    String paymentStatus = 'unpaid',
    String? paymentTransactionId,
    DateTime? paidAt,
  }) async {
    final addressMap = state.selectedAddressMap;
    if (selectedGroups.isEmpty) {
      emit(
        state.copyWith(
          status: CustomerOrdersStatus.error,
          errorMessage: 'يرجى تحديد صيدلية واحدة على الأقل لإتمام الطلب.',
        ),
      );
      return [];
    }
    if (addressMap == null) {
      emit(
        state.copyWith(
          status: CustomerOrdersStatus.error,
          errorMessage: 'يرجى اختيار أو إضافة عنوان التوصيل أولاً.',
        ),
      );
      return [];
    }

    emit(
      state.copyWith(
        status: CustomerOrdersStatus.submitting,
        clearError: true,
      ),
    );

    try {
      final createdOrders = await repository.createOrdersFromCart(
        pharmacyGroups: selectedGroups,
        deliveryAddress: addressMap,
        deliveryFeePerPharmacy: deliveryFeePerPharmacy,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        paymentTransactionId: paymentTransactionId,
        paidAt: paidAt,
      );

      for (final group in selectedGroups) {
        cartCubit.clearPharmacy(group.pharmacyId);
      }

      emit(
        state.copyWith(
          status: CustomerOrdersStatus.loaded,
          lastCreatedOrders: createdOrders,
          clearError: true,
        ),
      );
      return createdOrders;
    } catch (error) {
      emit(
        state.copyWith(
          status: CustomerOrdersStatus.error,
          errorMessage: error.toString(),
        ),
      );
      return [];
    }
  }

  Future<bool> cancelOrder(String orderId) async {
    try {
      await repository.cancelOrder(orderId);
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          errorMessage: error.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> requestReturn(String orderId, String reason) async {
    try {
      await repository.requestReturn(orderId, reason);
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          errorMessage: error.toString(),
        ),
      );
      return false;
    }
  }

  /// Adds all items from a previous [OrderModel] back into the customer's cart.
  Future<int> reorderToCart(
    OrderModel order,
    CustomerCartCubit cartCubit,
  ) async {
    final inventoryRepository =
        pharmacySearchRepository ?? FirebasePharmacySearchRepository();
    final pharmacies = await inventoryRepository.getPharmacies();
    PharmacyDetailModel? pharmacy;
    for (final candidate in pharmacies) {
      if (candidate.id == order.pharmacyId) {
        pharmacy = candidate;
        break;
      }
    }
    if (pharmacy == null) return 0;
    final inventory = await inventoryRepository.getInventoryForPharmacy(
      order.pharmacyId,
    );
    final pricedInventory = await medicineApiService.applyOfficialPrices(
      inventory,
    );

    int addedCount = 0;
    for (final orderItem in order.items) {
      PharmacyInventoryItemModel? matchedItem;
      for (final inv in pricedInventory) {
        if (inv.medicineId == orderItem.medicineId ||
            inv.name == orderItem.medicineName) {
          matchedItem = inv;
          break;
        }
      }

      if (matchedItem == null || !matchedItem.canPurchase) {
        continue;
      }

      final quantityToAdd = orderItem.quantity < matchedItem.availableQuantity
          ? orderItem.quantity
          : matchedItem.availableQuantity;
      for (int i = 0; i < quantityToAdd; i++) {
        if (cartCubit.addToCart(matchedItem, pharmacy)) {
          addedCount++;
        }
      }
    }
    return addedCount;
  }

  @override
  Future<void> close() {
    _ordersSubscription?.cancel();
    return super.close();
  }
}
