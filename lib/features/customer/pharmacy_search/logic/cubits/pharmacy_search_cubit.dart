import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';

import '../../data/models/pharmacy_search_result_model.dart';
import '../../data/models/pharmacy_search_bounds.dart';
import '../../data/models/pharmacy_sort_option.dart';
import '../../data/models/search_filter_options.dart';
import '../../data/repositories/firebase_pharmacy_search_repository.dart';
import '../../data/repositories/pharmacy_search_repository.dart';
import 'pharmacy_search_state.dart';

class LocationAccessException implements Exception {
  final String code;
  final Object? cause;

  const LocationAccessException(this.code, [this.cause]);

  @override
  String toString() => cause == null ? code : '$code: $cause';
}

class PharmacySearchCubit extends Cubit<PharmacySearchState> {
  final PharmacySearchRepository repository;
  final MedicineApiService medicineApiService;
  StreamSubscription<List<PharmacyDetailModel>>? _pharmaciesSubscription;
  StreamSubscription<List<PharmacyInventoryItemModel>>?
  _inventoriesSubscription;
  Timer? _inventoryRefreshTimer;
  List<PharmacyInventoryItemModel>? _pendingInventories;
  List<PharmacyInventoryItemModel>? _lastReceivedInventories;
  List<String>? _lastPharmacyIds;
  bool _inventoryRefreshRunning = false;
  int _priceRefreshGeneration = 0;

  PharmacySearchCubit({
    required this.repository,
    MedicineApiService? medicineApiService,
    bool useDemoData = false,
  }) : medicineApiService = medicineApiService ?? MedicineApiService(),
       super(
         PharmacySearchState(
           status: PharmacySearchStatus.loaded,
           allPharmacies: useDemoData
               ? FirebasePharmacySearchRepository.defaultPharmacies
               : const [],
           allInventories: useDemoData
               ? FirebasePharmacySearchRepository.generateMultiPharmacyInventory()
                     .values
                     .expand((list) => list)
                     .toList()
               : const [],
         ),
       ) {
    // Process initial results immediately
    final initialResults = _computeResults(
      state.allPharmacies,
      state.allInventories,
      state.searchQuery,
      state.sortOption,
      state.filters,
      userLatitude: state.userLatitude,
      userLongitude: state.userLongitude,
    );
    emit(state.copyWith(results: initialResults));
  }

  void loadData() {
    final latitude = state.userLatitude;
    final longitude = state.userLongitude;
    if (latitude == null || longitude == null) {
      emit(
        state.copyWith(
          status: PharmacySearchStatus.initial,
          results: const [],
          allPharmacies: const [],
          allInventories: const [],
          clearErrorMessage: true,
        ),
      );
      return;
    }

    _inventoryRefreshTimer?.cancel();
    _pendingInventories = null;
    _lastReceivedInventories = null;
    _lastPharmacyIds = null;
    _priceRefreshGeneration++;
    emit(
      state.copyWith(
        status: PharmacySearchStatus.loading,
        results: const [],
        allPharmacies: const [],
        allInventories: const [],
        clearErrorMessage: true,
      ),
    );

    _pharmaciesSubscription?.cancel();
    _inventoriesSubscription?.cancel();

    final bounds = PharmacySearchBounds.around(
      latitude: latitude,
      longitude: longitude,
      radiusKm: 15,
    );
    _pharmaciesSubscription = repository
        .getPharmaciesStream(bounds)
        .listen(
          (pharmacies) {
            final results = _computeResults(
              pharmacies,
              state.allInventories,
              state.searchQuery,
              state.sortOption,
              state.filters,
              userLatitude: state.userLatitude,
              userLongitude: state.userLongitude,
            );
            emit(
              state.copyWith(
                allPharmacies: pharmacies,
                results: results,
                categories: _extractCategories(state.allInventories),
              ),
            );
            final pharmacyIds =
                pharmacies.map((pharmacy) => pharmacy.id).toList()..sort();
            if (_samePharmacyIds(_lastPharmacyIds, pharmacyIds)) return;
            _lastPharmacyIds = pharmacyIds;
            unawaited(_inventoriesSubscription?.cancel());
            _pendingInventories = null;
            _lastReceivedInventories = null;
            _priceRefreshGeneration++;
            _inventoriesSubscription = repository
                .getInventoryForPharmaciesStream(pharmacyIds)
                .listen(
                  _queueInventoryRefresh,
                  onError: (Object error, StackTrace stackTrace) {
                    _handleNearbyLoadError(error, stackTrace);
                  },
                );
          },
          onError: (Object error, StackTrace stackTrace) {
            _handleNearbyLoadError(error, stackTrace);
          },
        );
  }

  void _handleNearbyLoadError(Object error, StackTrace stackTrace) {
        debugPrint('Nearby pharmacy query failed: $error\n$stackTrace');
        emit(
          state.copyWith(
            status: PharmacySearchStatus.error,
            errorMessage:
                'تعذر تحميل الصيدليات القريبة. يرجى المحاولة مرة أخرى لاحقاً.',
          ),
        );
  }

  bool _samePharmacyIds(List<String>? previous, List<String> current) {
    if (previous == null || previous.length != current.length) return false;
    for (var index = 0; index < previous.length; index++) {
      if (previous[index] != current[index]) return false;
    }
    return true;
  }

  void _queueInventoryRefresh(List<PharmacyInventoryItemModel> inventories) {
    if (_sameInventorySnapshot(_lastReceivedInventories, inventories)) return;
    _lastReceivedInventories = List.unmodifiable(inventories);
    _pendingInventories = inventories;
    _inventoryRefreshTimer?.cancel();
    _inventoryRefreshTimer = Timer(const Duration(milliseconds: 120), () {
      unawaited(_drainInventoryRefreshes());
    });
  }

  Future<void> _drainInventoryRefreshes() async {
    if (_inventoryRefreshRunning || isClosed) return;
    _inventoryRefreshRunning = true;
    try {
      while (_pendingInventories != null && !isClosed) {
        final inventories = _pendingInventories!;
        _pendingInventories = null;
        await _applyOfficialPrices(inventories);
      }
    } finally {
      _inventoryRefreshRunning = false;
      if (_pendingInventories != null && !isClosed) {
        unawaited(_drainInventoryRefreshes());
      }
    }
  }

  Future<void> _applyOfficialPrices(
    List<PharmacyInventoryItemModel> inventories,
  ) async {
    final generation = ++_priceRefreshGeneration;
    try {
      final pricedInventories = await medicineApiService.applyOfficialPrices(
        inventories,
      );
      if (isClosed || generation != _priceRefreshGeneration) return;
      emit(
        state.copyWith(
          allInventories: pricedInventories,
          results: _computeResults(
            state.allPharmacies,
            pricedInventories,
            state.searchQuery,
            state.sortOption,
            state.filters,
            userLatitude: state.userLatitude,
            userLongitude: state.userLongitude,
          ),
          categories: _extractCategories(pricedInventories),
          status: PharmacySearchStatus.loaded,
          clearErrorMessage: true,
        ),
      );
    } on Exception catch (error) {
      if (isClosed || generation != _priceRefreshGeneration) return;
      emit(
        state.copyWith(
          status: PharmacySearchStatus.error,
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

  void updateSearchQuery(String query) {
    final results = _computeResults(
      state.allPharmacies,
      state.allInventories,
      query,
      state.sortOption,
      state.filters,
      userLatitude: state.userLatitude,
      userLongitude: state.userLongitude,
    );
    emit(
      state.copyWith(
        searchQuery: query,
        results: results,
        status: PharmacySearchStatus.loaded,
        clearErrorMessage: true,
      ),
    );
  }

  void clearSearch() {
    updateSearchQuery('');
  }

  void updateSortOption(PharmacySortOption option) {
    final results = _computeResults(
      state.allPharmacies,
      state.allInventories,
      state.searchQuery,
      option,
      state.filters,
      userLatitude: state.userLatitude,
      userLongitude: state.userLongitude,
    );
    emit(state.copyWith(sortOption: option, results: results));
  }

  void updateFilters(SearchFilterOptions filters) {
    final results = _computeResults(
      state.allPharmacies,
      state.allInventories,
      state.searchQuery,
      state.sortOption,
      filters,
      userLatitude: state.userLatitude,
      userLongitude: state.userLongitude,
    );
    emit(state.copyWith(filters: filters, results: results));
  }

  void resetFilters() {
    updateFilters(const SearchFilterOptions());
  }

  Future<void> requestCurrentLocation() async {
    emit(
      state.copyWith(
        status: PharmacySearchStatus.loading,
        isRequestingLocation: true,
        clearLocationError: true,
      ),
    );
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationAccessException('disabled');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationAccessException('permanentlyDenied');
      }
      if (permission == LocationPermission.denied) {
        throw const LocationAccessException('denied');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      updateUserCoordinates(position.latitude, position.longitude);
      loadData();
    } on LocationAccessException catch (error) {
      emit(
        state.copyWith(
          status: state.userLatitude == null
              ? PharmacySearchStatus.initial
              : PharmacySearchStatus.loaded,
          isRequestingLocation: false,
          locationErrorCode: error.code,
        ),
      );
      rethrow;
    } on Exception catch (error) {
      final locationError = LocationAccessException('unavailable', error);
      emit(
        state.copyWith(
          status: state.userLatitude == null
              ? PharmacySearchStatus.initial
              : PharmacySearchStatus.loaded,
          isRequestingLocation: false,
          locationErrorCode: locationError.code,
          errorMessage: locationError.toString(),
        ),
      );
      throw locationError;
    }
  }

  Future<void> initialize() async {
    try {
      await requestCurrentLocation();
    } on LocationAccessException {
      // The state carries the specific permission/service error for the screen.
    }
  }

  void updateUserCoordinates(double latitude, double longitude) {
    if (!latitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        !longitude.isFinite ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('User coordinates are outside valid ranges.');
    }

    final results = _computeResults(
      state.allPharmacies,
      state.allInventories,
      state.searchQuery,
      state.sortOption,
      state.filters,
      userLatitude: latitude,
      userLongitude: longitude,
    );
    emit(
      state.copyWith(
        userLatitude: latitude,
        userLongitude: longitude,
        results: results,
        isRequestingLocation: false,
        clearLocationError: true,
        clearErrorMessage: true,
      ),
    );
  }

  void selectCategory(String category) {
    final newFilters = state.filters.copyWith(selectedCategory: category);
    updateFilters(newFilters);
  }

  static List<PharmacySearchResultModel> _computeResults(
    List<PharmacyDetailModel> pharmacies,
    List<PharmacyInventoryItemModel> inventories,
    String query,
    PharmacySortOption sortOption,
    SearchFilterOptions filters, {
    double? userLatitude,
    double? userLongitude,
  }) {
    final cleanQuery = query.trim().toLowerCase();
    final results = <PharmacySearchResultModel>[];

    // Group inventories by pharmacyId
    final inventoryByPharmacy = <String, List<PharmacyInventoryItemModel>>{};
    for (final item in inventories) {
      inventoryByPharmacy.putIfAbsent(item.pharmacyId, () => []).add(item);
    }

    for (final pharmacy in pharmacies) {
      if (userLatitude == null ||
          userLongitude == null ||
          !pharmacy.hasValidCoordinates) {
        continue;
      }
      final distanceKm = calculateDistanceKm(
        userLatitude,
        userLongitude,
        pharmacy.latitude,
        pharmacy.longitude,
      );
      if (!distanceKm.isFinite || distanceKm > 15) continue;

      final pharmacyWithDistance = pharmacy.copyWith(distanceKm: distanceKm);
      // 1. Pharmacy-level filtering
      if (filters.openOnly && !pharmacy.isOpen) continue;
      if (filters.verifiedOnly && !pharmacy.isVerified) continue;

      final deliveryMinutes = _parseDeliveryMinutes(pharmacy.deliveryTime);
      if (filters.fastDeliveryOnly && deliveryMinutes > 30) continue;

      final pharmacyItems = inventoryByPharmacy[pharmacy.id] ?? [];

      // 2. Medicine-level filtering
      // By default, matched items only include medicines that are in stock and available
      var matched = pharmacyItems.where((item) => item.canPurchase).toList();

      // Category filter
      if (filters.selectedCategory != 'الكل') {
        matched = matched
            .where(
              (item) => item.category.trim() == filters.selectedCategory.trim(),
            )
            .toList();
      }

      // Stock filter
      if (filters.inStockOnly) {
        matched = matched.where((item) => item.canPurchase).toList();
      }

      // Dosage Form filter
      if (filters.medicineForm != null && filters.medicineForm!.isNotEmpty) {
        final formName = filters.medicineForm!;
        matched = matched.where((item) {
          if (formName.contains('أقراص') && item.form == MedicineForm.tablet) {
            return true;
          }
          if (formName.contains('كبسول') && item.form == MedicineForm.capsule) {
            return true;
          }
          if (formName.contains('شراب') && item.form == MedicineForm.syrup) {
            return true;
          }
          return item.unitDescription.contains(formName) ||
              item.name.contains(formName);
        }).toList();
      }

      // Query filter: Verify medicine is available in stock before returning pharmacy
      if (cleanQuery.isNotEmpty) {
        final matchesPharmacyName = pharmacy.name.toLowerCase().contains(
          cleanQuery,
        );
        if (!matchesPharmacyName) {
          matched = matched.where((item) {
            // Must be available in stock in this pharmacy
            if (!item.canPurchase) return false;

            final name = item.name.toLowerCase();
            final generic = item.genericName.toLowerCase();
            final desc = item.description.toLowerCase();
            return name.contains(cleanQuery) ||
                generic.contains(cleanQuery) ||
                desc.contains(cleanQuery);
          }).toList();
          // If query was medicine specific and no in-stock medicine matched, skip pharmacy
          if (matched.isEmpty) continue;
        }
      }

      // If user filtered by category, form, or inStockOnly and 0 medicines matched, skip pharmacy
      if ((filters.selectedCategory != 'الكل' ||
              (filters.medicineForm != null &&
                  filters.medicineForm!.isNotEmpty) ||
              filters.inStockOnly) &&
          matched.isEmpty) {
        continue;
      }

      // Compute lowest price
      double? lowestPrice;
      if (matched.isNotEmpty) {
        lowestPrice = matched
            .map((e) => e.price)
            .reduce((a, b) => a < b ? a : b);
      }

      results.add(
        PharmacySearchResultModel(
          pharmacy: pharmacyWithDistance,
          matchedMedicines: matched,
          totalMedicineCount: pharmacyItems
              .where((item) => item.stockVerified)
              .length,
          lowestPrice: lowestPrice,
          deliveryMinutes: deliveryMinutes,
        ),
      );
    }

    // 3. Sorting
    switch (sortOption) {
      case PharmacySortOption.nearest:
        _sortNearestFirst(results);
        break;
      case PharmacySortOption.highestRating:
        results.sort((a, b) => b.pharmacy.rating.compareTo(a.pharmacy.rating));
        break;
      case PharmacySortOption.fastestDelivery:
        results.sort((a, b) => a.deliveryMinutes.compareTo(b.deliveryMinutes));
        break;
      case PharmacySortOption.lowestPrice:
        results.sort((a, b) {
          final priceA = a.lowestPrice ?? double.infinity;
          final priceB = b.lowestPrice ?? double.infinity;
          if (priceA != priceB) {
            return priceA.compareTo(priceB);
          }
          return a.pharmacy.distanceKm.compareTo(b.pharmacy.distanceKm);
        });
        break;
    }

    return results;
  }

  static double calculateDistanceKm(
    double latitude1,
    double longitude1,
    double latitude2,
    double longitude2,
  ) {
    const earthRadiusKm = 6371.0;
    final latitudeDelta = _degreesToRadians(latitude2 - latitude1);
    final longitudeDelta = _degreesToRadians(longitude2 - longitude1);
    final startLatitude = _degreesToRadians(latitude1);
    final endLatitude = _degreesToRadians(latitude2);
    final haversine =
        math.pow(math.sin(latitudeDelta / 2), 2) +
        math.cos(startLatitude) *
            math.cos(endLatitude) *
            math.pow(math.sin(longitudeDelta / 2), 2);
    return 2 * earthRadiusKm * math.asin(math.sqrt(haversine.clamp(0, 1)));
  }

  static double _degreesToRadians(double degrees) => degrees * math.pi / 180;

  static void _sortNearestFirst(List<PharmacySearchResultModel> results) {
    results.sort((left, right) {
      final leftDistance = left.pharmacy.distanceKm;
      final rightDistance = right.pharmacy.distanceKm;
      if (!leftDistance.isFinite && !rightDistance.isFinite) {
        return left.pharmacy.name.compareTo(right.pharmacy.name);
      }
      if (!leftDistance.isFinite) return 1;
      if (!rightDistance.isFinite) return -1;
      return leftDistance.compareTo(rightDistance);
    });
  }

  static int _parseDeliveryMinutes(String raw) {
    final matches = RegExp(r'\d+')
        .allMatches(raw)
        .map((m) => int.parse(m.group(0)!))
        .toList();
    if (matches.isEmpty) return 30;
    if (matches.length == 1) return matches.first;
    // Average or upper bound (e.g. 20-30 -> 25)
    return ((matches[0] + matches[1]) / 2).round();
  }

  static List<String> _extractCategories(
    List<PharmacyInventoryItemModel> items,
  ) {
    final list = <String>[
      'الكل',
      'مسكنات وحرارة',
      'البرد والإنفلونزا',
      'فيتامينات ومناعة',
      'أدوية الجهاز الهضمي',
      'مضادات حيوية',
    ];
    for (final item in items) {
      if (item.category.isNotEmpty && !list.contains(item.category)) {
        list.add(item.category);
      }
    }
    return list;
  }

  @override
  Future<void> close() {
    _inventoryRefreshTimer?.cancel();
    _pharmaciesSubscription?.cancel();
    _inventoriesSubscription?.cancel();
    return super.close();
  }
}
