import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:depi_final_project/features/customer/cart/data/repositories/customer_cart_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/cart_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'customer_cart_state.dart';

class CustomerCartCubit extends Cubit<CustomerCartState> {
  final CustomerCartRepository? repository;
  final MedicineApiService medicineApiService;
  String? _activeUserId;

  CustomerCartCubit({
    CustomerCartState? initialState,
    this.repository,
    MedicineApiService? medicineApiService,
  }) : medicineApiService = medicineApiService ?? MedicineApiService(),
       super(initialState ?? const CustomerCartState());

  Future<void> syncWithCustomer(String? userId) async {
    final normalized = (userId != null && userId.isNotEmpty) ? userId : null;
    if (normalized == null) {
      _activeUserId = null;
      emit(const CustomerCartState());
      return;
    }
    _activeUserId = normalized;
    final repo = repository ?? CustomerCartRepository();
    final persisted = await repo.loadCart(normalized);
    if (isClosed || _activeUserId != normalized) return;
    if (persisted.items.isNotEmpty) {
      try {
        final refreshedItems = await medicineApiService.applyOfficialPrices(
          persisted.items.values.map((cartItem) => cartItem.item),
        );
        if (isClosed || _activeUserId != normalized) return;
        final refreshedById = {
          for (final item in refreshedItems) item.id: item,
        };
        final cartItems = {
          for (final entry in persisted.items.entries)
            entry.key: entry.value.copyWith(
              item: refreshedById[entry.value.item.id] ?? entry.value.item,
            ),
        };
        emit(
          CustomerCartState(
            items: cartItems,
            selectedPharmacyIds: persisted.selectedPharmacyIds,
          ),
        );
        unawaited(
          repo.saveCart(
            userId: normalized,
            items: cartItems,
            selectedPharmacyIds: persisted.selectedPharmacyIds,
          ),
        );
      } on Exception catch (error) {
        if (isClosed || _activeUserId != normalized) return;
        emit(
          CustomerCartState(
            items: persisted.items,
            selectedPharmacyIds: persisted.selectedPharmacyIds,
            priceRefreshError: 'تعذر تحديث أسعار الأدوية: $error',
          ),
        );
      }
    }
  }

  void _persistCart() {
    final uid = _activeUserId;
    if (uid == null || uid.isEmpty) return;
    final repo = repository ?? CustomerCartRepository();
    unawaited(
      repo.saveCart(
        userId: uid,
        items: state.items,
        selectedPharmacyIds: state.selectedPharmacyIds,
      ),
    );
  }

  bool addToCart(
    PharmacyInventoryItemModel item,
    PharmacyDetailModel pharmacy,
  ) {
    if (!item.isAvailable || item.quantity <= 0) {
      return false;
    }

    final key = '${pharmacy.id}_${item.id}';
    final updatedItems = Map<String, CartItemModel>.from(state.items);
    final currentQuantity = updatedItems[key]?.quantity ?? 0;

    updatedItems[key] = CartItemModel(
      item: item,
      quantity: currentQuantity + 1,
      pharmacyId: pharmacy.id,
      pharmacyName: pharmacy.name,
      pharmacyAddress: pharmacy.address,
      pharmacyDeliveryTime: pharmacy.deliveryTime,
      pharmacy: pharmacy,
    );

    final updatedSelections = Set<String>.from(state.selectedPharmacyIds)
      ..add(pharmacy.id);

    emit(
      state.copyWith(
        items: updatedItems,
        selectedPharmacyIds: updatedSelections,
        clearPriceRefreshError: true,
      ),
    );
    _persistCart();
    return true;
  }

  void incrementQuantity(String cartKey) {
    final existing = state.items[cartKey];
    if (existing == null) return;

    final updatedItems = Map<String, CartItemModel>.from(state.items);
    updatedItems[cartKey] = existing.copyWith(
      quantity: existing.quantity + 1,
    );

    emit(state.copyWith(items: updatedItems, clearPriceRefreshError: true));
  }

  void decrementQuantity(String cartKey) {
    final existing = state.items[cartKey];
    if (existing == null) return;

    final updatedItems = Map<String, CartItemModel>.from(state.items);

    if (existing.quantity <= 1) {
      updatedItems.remove(cartKey);
    } else {
      updatedItems[cartKey] = existing.copyWith(
        quantity: existing.quantity - 1,
      );
    }

    // If no more items from this pharmacy, remove from selections
    final remainingPharmacies =
        updatedItems.values.map((e) => e.effectivePharmacyId).toSet();
    final updatedSelections = Set<String>.from(state.selectedPharmacyIds)
      ..retainAll(remainingPharmacies);

    emit(
      state.copyWith(
        items: updatedItems,
        selectedPharmacyIds: updatedSelections,
        clearPriceRefreshError: true,
      ),
    );
  }

  void removeFromCart(String cartKey) {
    final existing = state.items[cartKey];
    if (existing == null) return;

    final updatedItems = Map<String, CartItemModel>.from(state.items);
    updatedItems.remove(cartKey);

    final remainingPharmacies =
        updatedItems.values.map((e) => e.effectivePharmacyId).toSet();
    final updatedSelections = Set<String>.from(state.selectedPharmacyIds)
      ..retainAll(remainingPharmacies);

    emit(
      state.copyWith(
        items: updatedItems,
        selectedPharmacyIds: updatedSelections,
        clearPriceRefreshError: true,
      ),
    );
  }

  void togglePharmacySelection(String pharmacyId) {
    final updatedSelections = Set<String>.from(state.selectedPharmacyIds);
    if (updatedSelections.contains(pharmacyId)) {
      updatedSelections.remove(pharmacyId);
    } else {
      updatedSelections.add(pharmacyId);
    }

    emit(
      state.copyWith(
        selectedPharmacyIds: updatedSelections,
        clearPriceRefreshError: true,
      ),
    );
  }

  void selectOnlyPharmacy(String pharmacyId) {
    emit(
      state.copyWith(
        selectedPharmacyIds: {pharmacyId},
        clearPriceRefreshError: true,
      ),
    );
  }

  void selectAllPharmacies() {
    final allPharmacies =
        state.items.values.map((e) => e.effectivePharmacyId).toSet();
    emit(
      state.copyWith(
        selectedPharmacyIds: allPharmacies,
        clearPriceRefreshError: true,
      ),
    );
  }

  void setSelectedPharmacies(Set<String> pharmacyIds) {
    final validIds =
        state.items.values.map((e) => e.effectivePharmacyId).toSet();
    final filtered = pharmacyIds.where(validIds.contains).toSet();
    emit(
      state.copyWith(
        selectedPharmacyIds: filtered,
        clearPriceRefreshError: true,
      ),
    );
  }

  void deselectAllPharmacies() {
    emit(
      state.copyWith(
        selectedPharmacyIds: {},
        clearPriceRefreshError: true,
      ),
    );
  }

  void clearPharmacy(String pharmacyId) {
    final updatedItems = Map<String, CartItemModel>.from(state.items)
      ..removeWhere((key, item) => item.effectivePharmacyId == pharmacyId);

    final updatedSelections = Set<String>.from(state.selectedPharmacyIds)
      ..remove(pharmacyId);

    emit(
      state.copyWith(
        items: updatedItems,
        selectedPharmacyIds: updatedSelections,
      ),
    );
    _persistCart();
  }

  void clearCart() {
    emit(const CustomerCartState());
    _persistCart();
  }
}
