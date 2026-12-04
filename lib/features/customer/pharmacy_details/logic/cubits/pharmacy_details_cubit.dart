import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/cart_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/firebase_pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';

import 'pharmacy_details_state.dart';

class PharmacyDetailsCubit extends Cubit<PharmacyDetailsState> {
  final PharmacyDetailsRepository repository;
  final MedicineApiService medicineApiService;
  StreamSubscription<PharmacyDetailModel>? _pharmacySubscription;
  StreamSubscription<List<PharmacyInventoryItemModel>>? _inventorySubscription;
  Timer? _inventoryRefreshTimer;
  List<PharmacyInventoryItemModel>? _pendingInventories;
  List<PharmacyInventoryItemModel>? _lastReceivedInventories;
  List<PharmacyInventoryItemModel>? _catalogItems;
  String? _catalogPharmacyId;
  bool _inventoryRefreshRunning = false;
  int _priceRefreshGeneration = 0;

  PharmacyDetailsCubit({
    required this.repository,
    MedicineApiService? medicineApiService,
    String pharmacyId = 'pharmacy_al_nour',
    PharmacyDetailModel? initialPharmacy,
    String initialSearchQuery = '',
  }) : medicineApiService = medicineApiService ?? MedicineApiService(),
       super(
         PharmacyDetailsState(
           status: initialPharmacy == null
               ? PharmacyDetailsStatus.initial
               : PharmacyDetailsStatus.loaded,
           pharmacy: initialPharmacy,
           allItems: const [],
           filteredItems: const [],
           searchQuery: initialSearchQuery,
           categories: const [
             'جميع الأدوية',
             'مسكنات وحرارة',
             'البرد والإنفلونزا',
             'فيتامينات ومناعة',
             'أدوية الجهاز الهضمي',
           ],
         ),
       );

  void loadPharmacyDetails(String pharmacyId) {
    _inventoryRefreshTimer?.cancel();
    _pendingInventories = null;
    _lastReceivedInventories = null;
    _catalogItems = null;
    _catalogPharmacyId = pharmacyId;
    _priceRefreshGeneration++;
    emit(state.copyWith(status: PharmacyDetailsStatus.loading));

    _pharmacySubscription?.cancel();
    _inventorySubscription?.cancel();

    _pharmacySubscription = repository
        .getPharmacyDetailsStream(pharmacyId)
        .listen(
          (pharmacy) {
            emit(state.copyWith(pharmacy: pharmacy));
          },
          onError: (dynamic error) {
            emit(
              state.copyWith(
                status: PharmacyDetailsStatus.error,
                errorMessage: error.toString(),
              ),
            );
          },
        );

    _inventorySubscription = repository
        .getPharmacyInventoryStream(pharmacyId)
        .listen(
          (items) {
            _queueInventoryRefresh(items);
          },
          onError: (dynamic error) {
            emit(
              state.copyWith(
                status: PharmacyDetailsStatus.error,
                errorMessage: error.toString(),
              ),
            );
          },
        );
  }

  void _queueInventoryRefresh(List<PharmacyInventoryItemModel> items) {
    if (_sameInventorySnapshot(_lastReceivedInventories, items)) return;
    final isInitialSnapshot = _lastReceivedInventories == null;
    _lastReceivedInventories = List.unmodifiable(items);
    _pendingInventories = items;
    _inventoryRefreshTimer?.cancel();
    if (isInitialSnapshot) {
      unawaited(_drainInventoryRefreshes());
      return;
    }
    _inventoryRefreshTimer = Timer(const Duration(milliseconds: 120), () {
      unawaited(_drainInventoryRefreshes());
    });
  }

  Future<void> _drainInventoryRefreshes() async {
    if (_inventoryRefreshRunning || isClosed) return;
    _inventoryRefreshRunning = true;
    try {
      while (_pendingInventories != null && !isClosed) {
        final items = _pendingInventories!;
        _pendingInventories = null;
        final pharmacyId = state.pharmacy?.id;
        if (pharmacyId != null) {
          await _applyOfficialPrices(items, pharmacyId);
        }
      }
    } finally {
      _inventoryRefreshRunning = false;
      if (_pendingInventories != null && !isClosed) {
        unawaited(_drainInventoryRefreshes());
      }
    }
  }

  Future<void> _applyOfficialPrices(
    List<PharmacyInventoryItemModel> items,
    String pharmacyId,
  ) async {
    final generation = ++_priceRefreshGeneration;
    try {
      final List<PharmacyInventoryItemModel> pricedItems;
      if (_catalogItems == null || _catalogPharmacyId != pharmacyId) {
        final catalog = await medicineApiService.loadUnifiedCatalog(
          pharmacyId: pharmacyId,
          firestoreInventory: items,
        );
        if (isClosed || generation != _priceRefreshGeneration) return;
        _catalogItems = catalog
            .where((item) => !item.stockVerified)
            .toList(growable: false);
        _catalogPharmacyId = pharmacyId;
        pricedItems = catalog;
      } else {
        final inventory = await medicineApiService.applyOfficialPrices(items);
        if (isClosed || generation != _priceRefreshGeneration) return;
        pricedItems = medicineApiService.mergeInventoryAndCatalog(
          inventory: inventory,
          catalog: _catalogItems!,
        );
      }
      if (isClosed || generation != _priceRefreshGeneration) return;
      emit(
        state.copyWith(
          allItems: pricedItems,
          filteredItems: _filterItems(
            pricedItems,
            state.selectedCategory,
            state.searchQuery,
          ),
          categories: _extractCategories(pricedItems),
          status: PharmacyDetailsStatus.loaded,
          clearErrorMessage: true,
        ),
      );
    } on Exception catch (error) {
      if (isClosed || generation != _priceRefreshGeneration) return;
      emit(
        state.copyWith(
          status: PharmacyDetailsStatus.error,
          errorMessage: 'تعذر تحديث أسعار الأدوية: $error',
        ),
      );
    }
  }

  static bool _sameInventorySnapshot(
    List<PharmacyInventoryItemModel>? previous,
    List<PharmacyInventoryItemModel> current,
  ) {
    if (previous == null || previous.length != current.length) return false;
    final previousById = {for (final item in previous) item.id: item};
    if (previousById.length != current.length) return false;
    for (final item in current) {
      final old = previousById[item.id];
      if (old == null ||
          old.pharmacyId != item.pharmacyId ||
          old.medicineId != item.medicineId ||
          old.name != item.name ||
          old.genericName != item.genericName ||
          old.description != item.description ||
          old.category != item.category ||
          old.price != item.price ||
          old.priceVerified != item.priceVerified ||
          old.quantity != item.quantity ||
          old.reservedQuantity != item.reservedQuantity ||
          old.stockVerified != item.stockVerified ||
          old.unitDescription != item.unitDescription ||
          old.form != item.form ||
          old.iconType != item.iconType ||
          old.isAvailable != item.isAvailable ||
          old.publicVisible != item.publicVisible) {
        return false;
      }
    }
    return true;
  }

  void selectCategory(String category) {
    // Clean string comparison (strip counts like "(120)")
    final cleanCategory = _cleanCategoryName(category);
    final filtered = _filterItems(
      state.allItems,
      cleanCategory,
      state.searchQuery,
    );
    emit(
      state.copyWith(selectedCategory: cleanCategory, filteredItems: filtered),
    );
  }

  void updateSearchQuery(String query) {
    final filtered = _filterItems(
      state.allItems,
      state.selectedCategory,
      query,
    );
    emit(state.copyWith(searchQuery: query, filteredItems: filtered));
  }

  void clearSearch() {
    updateSearchQuery('');
  }

  bool addToCart(PharmacyInventoryItemModel item) {
    if (!item.canPurchase) {
      return false; // Out of stock cannot be added
    }

    final updatedCart = Map<String, CartItemModel>.from(state.cart);
    final currentQuantity = updatedCart[item.id]?.quantity ?? 0;
    if (currentQuantity >= item.availableQuantity) return false;
    final pharmacy = state.pharmacy;
    final phId = item.pharmacyId.isNotEmpty
        ? item.pharmacyId
        : (pharmacy?.id ?? 'pharmacy_al_nour');
    final phName = pharmacy?.name ?? 'صيدلية النور';

    updatedCart[item.id] = CartItemModel(
      item: item,
      quantity: currentQuantity + 1,
      pharmacyId: phId,
      pharmacyName: phName,
      pharmacyAddress: pharmacy?.address,
      pharmacyDeliveryTime: pharmacy?.deliveryTime,
      pharmacy: pharmacy,
    );

    _emitCartUpdated(updatedCart);
    return true;
  }

  void removeFromCart(PharmacyInventoryItemModel item) {
    final updatedCart = Map<String, CartItemModel>.from(state.cart);
    final existing = updatedCart[item.id];
    if (existing == null) return;

    if (existing.quantity <= 1) {
      updatedCart.remove(item.id);
    } else {
      updatedCart[item.id] = existing.copyWith(quantity: existing.quantity - 1);
    }

    _emitCartUpdated(updatedCart);
  }

  void clearCart() {
    _emitCartUpdated({});
  }

  void setCartPreloadedForDemo() {
    // For exact match to screenshot:
    // Screenshot shows:
    // Cart total = 76 EGP
    // Cart badge = 2
    // Which matches Panadol Extra (45 EGP) + Congestal Tablets (31 EGP) = 76 EGP!
    final items = state.allItems.isNotEmpty
        ? state.allItems
        : FirebasePharmacyDetailsRepository.defaultInventory;
    final panadol = items.firstWhere(
      (e) => e.name.contains('Panadol'),
      orElse: () => items.first,
    );
    final congestal = items.firstWhere(
      (e) => e.name.contains('Congestal'),
      orElse: () => items.length > 1 ? items[1] : items.first,
    );
    final pharmacy = state.pharmacy;
    final phId = pharmacy?.id ?? 'pharmacy_al_nour';
    final phName = pharmacy?.name ?? 'صيدلية النور';

    final updatedCart = <String, CartItemModel>{
      panadol.id: CartItemModel(
        item: panadol,
        quantity: 1,
        pharmacyId: phId,
        pharmacyName: phName,
        pharmacyAddress: pharmacy?.address,
        pharmacyDeliveryTime: pharmacy?.deliveryTime,
        pharmacy: pharmacy,
      ),
      congestal.id: CartItemModel(
        item: congestal,
        quantity: 1,
        pharmacyId: phId,
        pharmacyName: phName,
        pharmacyAddress: pharmacy?.address,
        pharmacyDeliveryTime: pharmacy?.deliveryTime,
        pharmacy: pharmacy,
      ),
    };
    _emitCartUpdated(updatedCart);
  }

  void _emitCartUpdated(Map<String, CartItemModel> updatedCart) {
    double total = 0.0;
    int count = 0;
    for (final cartItem in updatedCart.values) {
      total += cartItem.totalPrice;
      count += cartItem.quantity;
    }

    emit(
      state.copyWith(cart: updatedCart, cartTotal: total, cartItemCount: count),
    );
  }

  List<String> _extractCategories(List<PharmacyInventoryItemModel> items) {
    final baseCategories = <String>[
      'جميع الأدوية',
      'مسكنات وحرارة',
      'البرد والإنفلونزا',
      'فيتامينات ومناعة',
      'أدوية الجهاز الهضمي',
    ];

    final foundCategories = items.map((e) => e.category).toSet();
    for (final cat in foundCategories) {
      if (cat.isNotEmpty && !baseCategories.any((b) => b.contains(cat))) {
        baseCategories.add(cat);
      }
    }
    return baseCategories;
  }

  String _cleanCategoryName(String raw) {
    if (raw.startsWith('جميع الأدوية')) return 'جميع الأدوية';
    return raw.trim();
  }

  static List<PharmacyInventoryItemModel> _filterItems(
    List<PharmacyInventoryItemModel> items,
    String category,
    String query,
  ) {
    var result = items
        .where(
          (item) =>
              item.publicVisible &&
              item.stockVerified &&
              item.isAvailable &&
              item.quantity > 0 &&
              item.reservedQuantity >= 0 &&
              item.availableQuantity > 0,
        )
        .toList();
    if (category != 'جميع الأدوية' && !category.startsWith('جميع الأدوية')) {
      result = result
          .where((item) => item.category.trim() == category)
          .toList();
    }
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isNotEmpty) {
      result = result.where((item) {
        final name = item.name.toLowerCase();
        final generic = item.genericName.toLowerCase();
        final desc = item.description.toLowerCase();
        return name.contains(cleanQuery) ||
            generic.contains(cleanQuery) ||
            desc.contains(cleanQuery);
      }).toList();
    }
    return result;
  }

  @override
  Future<void> close() {
    _inventoryRefreshTimer?.cancel();
    _pharmacySubscription?.cancel();
    _inventorySubscription?.cancel();
    return super.close();
  }
}
