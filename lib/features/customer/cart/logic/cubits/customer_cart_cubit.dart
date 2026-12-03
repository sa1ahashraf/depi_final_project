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
    late final PersistedCartData persisted;
    try {
      persisted = await repo.loadCart(normalized);
    } on Exception catch (error) {
      if (isClosed || _activeUserId != normalized) return;
      emit(
        CustomerCartState(
          cartPersistenceError: 'تعذر تحميل السلة المحفوظة: $error',
        ),
      );
      return;
    }
    if (isClosed || _activeUserId != normalized) return;
    if (persisted.items.isEmpty) {
      emit(const CustomerCartState());
    } else {
      try {
        final liveInventory = await repo.refreshInventoryItems(
          persisted.items.values,
        );
        final refreshedItems = await medicineApiService.applyOfficialPrices(
          persisted.items.values.map(
            (cartItem) => liveInventory[cartItem.item.id]!,
          ),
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
        _persistCart();
      } on Exception catch (error) {
        if (isClosed || _activeUserId != normalized) return;
        final unavailableItems = {
          for (final entry in persisted.items.entries)
            entry.key: entry.value.copyWith(
              item: entry.value.item.copyWith(
                price: 0,
                priceVerified: false,
                stockVerified: false,
                isAvailable: false,
              ),
            ),
        };
        emit(
          CustomerCartState(
            items: unavailableItems,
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
    final items = state.items;
    final selectedPharmacyIds = state.selectedPharmacyIds;
    unawaited(_saveCart(repo, uid, items, selectedPharmacyIds));
  }

  Future<void> _saveCart(
    CustomerCartRepository repo,
    String userId,
    Map<String, CartItemModel> items,
    Set<String> selectedPharmacyIds,
  ) async {
    try {
      await repo.saveCart(
        userId: userId,
        items: items,
        selectedPharmacyIds: selectedPharmacyIds,
      );
      if (!isClosed &&
          _activeUserId == userId &&
          state.cartPersistenceError != null) {
        emit(state.copyWith(clearCartPersistenceError: true));
      }
    } on Exception catch (error) {
      if (!isClosed && _activeUserId == userId) {
        emit(state.copyWith(cartPersistenceError: 'تعذر حفظ السلة: $error'));
      }
    }
  }

  bool addToCart(
    PharmacyInventoryItemModel item,
    PharmacyDetailModel pharmacy,
  ) {
    if (!item.canPurchase) {
      return false;
    }

    final key = '${pharmacy.id}_${item.id}';
    final updatedItems = Map<String, CartItemModel>.from(state.items);
    final currentQuantity = updatedItems[key]?.quantity ?? 0;
    if (currentQuantity >= item.availableQuantity) return false;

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
    if (!existing.item.canPurchase ||
        existing.quantity >= existing.item.availableQuantity) {
      return;
    }

    final updatedItems = Map<String, CartItemModel>.from(state.items);
    updatedItems[cartKey] = existing.copyWith(quantity: existing.quantity + 1);

    emit(state.copyWith(items: updatedItems, clearPriceRefreshError: true));
    _persistCart();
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
    final remainingPharmacies = updatedItems.values
        .map((e) => e.effectivePharmacyId)
        .toSet();
    final updatedSelections = Set<String>.from(state.selectedPharmacyIds)
      ..retainAll(remainingPharmacies);

    emit(
      state.copyWith(
        items: updatedItems,
        selectedPharmacyIds: updatedSelections,
        clearPriceRefreshError: true,
      ),
    );
    _persistCart();
  }

  void removeFromCart(String cartKey) {
    final existing = state.items[cartKey];
    if (existing == null) return;

    final updatedItems = Map<String, CartItemModel>.from(state.items);
    updatedItems.remove(cartKey);

    final remainingPharmacies = updatedItems.values
        .map((e) => e.effectivePharmacyId)
        .toSet();
    final updatedSelections = Set<String>.from(state.selectedPharmacyIds)
      ..retainAll(remainingPharmacies);

    emit(
      state.copyWith(
        items: updatedItems,
        selectedPharmacyIds: updatedSelections,
        clearPriceRefreshError: true,
      ),
    );
    _persistCart();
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
    _persistCart();
  }

  void selectOnlyPharmacy(String pharmacyId) {
    emit(
      state.copyWith(
        selectedPharmacyIds: {pharmacyId},
        clearPriceRefreshError: true,
      ),
    );
    _persistCart();
  }

  void selectAllPharmacies() {
    final allPharmacies = state.items.values
        .map((e) => e.effectivePharmacyId)
        .toSet();
    emit(
      state.copyWith(
        selectedPharmacyIds: allPharmacies,
        clearPriceRefreshError: true,
      ),
    );
    _persistCart();
  }

  void setSelectedPharmacies(Set<String> pharmacyIds) {
    final validIds = state.items.values
        .map((e) => e.effectivePharmacyId)
        .toSet();
    final filtered = pharmacyIds.where(validIds.contains).toSet();
    emit(
      state.copyWith(
        selectedPharmacyIds: filtered,
        clearPriceRefreshError: true,
      ),
    );
    _persistCart();
  }

  void deselectAllPharmacies() {
    emit(state.copyWith(selectedPharmacyIds: {}, clearPriceRefreshError: true));
    _persistCart();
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
