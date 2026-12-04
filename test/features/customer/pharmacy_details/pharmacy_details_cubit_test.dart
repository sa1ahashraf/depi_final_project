import 'dart:convert';

import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/logic/cubits/pharmacy_details_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/logic/cubits/pharmacy_details_state.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';

import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';

class MockPharmacyDetailsRepository implements PharmacyDetailsRepository {
  final _pharmacyController = StreamController<PharmacyDetailModel>.broadcast();
  final _inventoryController =
      StreamController<List<PharmacyInventoryItemModel>>.broadcast();

  final PharmacyDetailModel testPharmacy = PharmacyDetailModel(
    id: 'pharmacy_al_nour',
    name: 'صيدلية النور',
    address: 'شارع النصر، أمام مستشفى المعادي، عمارة 24',
    rating: 4.8,
    reviewCount: 5,
    distanceKm: 1.2,
    isOpen: true,
    isVerified: true,
    deliveryTime: '20-30 دقيقة',
    paymentMethods: const ['دفع عند الاستلام'],
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  final List<PharmacyInventoryItemModel> testInventory = generate120Medicines();

  @override
  Stream<PharmacyDetailModel> getPharmacyDetailsStream(
    String pharmacyId,
  ) async* {
    if (pharmacyId == 'pharmacy_al_nour') {
      yield testPharmacy;
    } else {
      throw StateError('Pharmacy $pharmacyId was not found.');
    }
    yield* _pharmacyController.stream;
  }

  @override
  Stream<List<PharmacyInventoryItemModel>> getPharmacyInventoryStream(
    String pharmacyId,
  ) async* {
    yield testInventory;
    yield* _inventoryController.stream;
  }

  @override
  Future<void> seedDefaultPharmacyData(String pharmacyId) async {}

  void dispose() {
    _pharmacyController.close();
    _inventoryController.close();
  }
}

void main() {
  late MockPharmacyDetailsRepository repository;
  late PharmacyDetailsCubit cubit;

  setUp(() {
    repository = MockPharmacyDetailsRepository();
    cubit = PharmacyDetailsCubit(
      repository: repository,
      medicineApiService: _localMedicineApiService(),
    );
  });

  tearDown(() {
    cubit.close();
    repository.dispose();
  });

  test('initial state is correct', () {
    expect(cubit.state.status, PharmacyDetailsStatus.initial);
    expect(cubit.state.pharmacy, isNull);
    expect(cubit.state.cartTotal, 0.0);
    expect(cubit.state.cartItemCount, 0);
  });

  test(
    'initialSearchQuery filters items on start and allows clearing',
    () async {
      final searchCubit = PharmacyDetailsCubit(
        repository: repository,
        medicineApiService: _localMedicineApiService(),
        initialSearchQuery: 'Panadol',
      );
      searchCubit.loadPharmacyDetails('pharmacy_al_nour');
      await pumpEventQueue();
      expect(searchCubit.state.searchQuery, 'Panadol');
      expect(
        searchCubit.state.filteredItems.every(
          (item) => item.name.contains('Panadol'),
        ),
        true,
      );

      searchCubit.clearSearch();
      expect(searchCubit.state.searchQuery, '');
      expect(searchCubit.state.filteredItems.length > 1, true);

      searchCubit.close();
    },
  );

  test('loadPharmacyDetails loads pharmacy and inventory correctly', () async {
    cubit.loadPharmacyDetails('pharmacy_al_nour');

    await pumpEventQueue();

    expect(cubit.state.status, PharmacyDetailsStatus.loaded);
    expect(cubit.state.pharmacy?.name, 'صيدلية النور');
    expect(cubit.state.allItems.length, greaterThan(120));
    expect(cubit.state.allItems.first.name, 'Panadol Extra');
    expect(
      cubit.state.allItems.any((item) => item.name == 'Amoxil 500 mg'),
      true,
    );
  });

  test('category selection filters items properly', () async {
    cubit.loadPharmacyDetails('pharmacy_al_nour');
    await pumpEventQueue();

    // Select category 'مسكنات وحرارة'
    cubit.selectCategory('مسكنات وحرارة');
    expect(cubit.state.selectedCategory, 'مسكنات وحرارة');
    expect(cubit.state.filteredItems.isNotEmpty, true);
    expect(cubit.state.filteredItems.first.name, 'Panadol Extra');

    // Select 'جميع الأدوية'
    cubit.selectCategory('جميع الأدوية');
    expect(cubit.state.selectedCategory, 'جميع الأدوية');
    expect(cubit.state.categories.first, 'جميع الأدوية');
    expect(
      cubit.state.categories.any((category) => category.contains('(')),
      isFalse,
    );
    expect(
      cubit.state.filteredItems.every(
        (item) => item.quantity > 0 && item.availableQuantity > 0,
      ),
      true,
    );
    expect(
      cubit.state.filteredItems.length,
      lessThan(cubit.state.allItems.length),
    );
  });

  test(
    'pharmacy details only show inventory with positive available stock',
    () async {
      final template = repository.testInventory.first;
      repository.testInventory
        ..clear()
        ..add(
          template.copyWith(
            id: 'available',
            quantity: 5,
            reservedQuantity: 0,
            isAvailable: true,
          ),
        )
        ..add(
          template.copyWith(
            id: 'zero-stock',
            quantity: 0,
            reservedQuantity: 0,
            isAvailable: true,
          ),
        )
        ..add(
          template.copyWith(
            id: 'negative-stock',
            quantity: -1,
            reservedQuantity: 0,
            isAvailable: true,
          ),
        )
        ..add(
          template.copyWith(
            id: 'reserved-stock',
            quantity: 2,
            reservedQuantity: 2,
            isAvailable: true,
          ),
        )
        ..add(
          template.copyWith(
            id: 'invalid-reservation',
            quantity: 5,
            reservedQuantity: -1,
            isAvailable: true,
          ),
        );

      cubit.loadPharmacyDetails('pharmacy_al_nour');
      await pumpEventQueue();

      final visibleIds = cubit.state.filteredItems.map((item) => item.id);
      expect(visibleIds, contains('available'));
      expect(visibleIds, isNot(contains('zero-stock')));
      expect(visibleIds, isNot(contains('negative-stock')));
      expect(visibleIds, isNot(contains('reserved-stock')));
      expect(visibleIds, isNot(contains('invalid-reservation')));
    },
  );

  test(
    'searching medicines filters by name, generic name, and description',
    () async {
      cubit.loadPharmacyDetails('pharmacy_al_nour');
      await pumpEventQueue();

      // Search by English name
      cubit.updateSearchQuery('Panadol');
      expect(cubit.state.searchQuery, 'Panadol');
      expect(
        cubit.state.filteredItems.any((item) => item.name == 'Panadol Extra'),
        true,
      );

      // Search by Arabic generic name
      cubit.updateSearchQuery('باراسيتامول');
      expect(
        cubit.state.filteredItems.any((item) => item.name == 'Panadol Extra'),
        true,
      );
      expect(
        cubit.state.filteredItems.any(
          (item) => item.name == 'Congestal Tablets',
        ),
        true,
      );

      // Clear search restores full inventory
      cubit.clearSearch();
      expect(cubit.state.searchQuery, '');
      expect(
        cubit.state.filteredItems.every(
          (item) => item.quantity > 0 && item.availableQuantity > 0,
        ),
        true,
      );
    },
  );

  test('adding to cart updates total amount and item count', () async {
    cubit.loadPharmacyDetails('pharmacy_al_nour');
    await pumpEventQueue();

    final panadol = cubit.state.allItems[0]; // 45 EGP
    final congestal = cubit.state.allItems[1]; // 31 EGP

    cubit.addToCart(panadol);
    expect(cubit.state.cartItemCount, 1);
    expect(cubit.state.cartTotal, 45.0);

    cubit.addToCart(congestal);
    // 45 + 31 = 76 EGP, count = 2 (Exact values seen in screenshot!)
    expect(cubit.state.cartItemCount, 2);
    expect(cubit.state.cartTotal, 76.0);
    expect(cubit.state.cart[panadol.id]?.effectivePharmacyName, 'صيدلية النور');
  });

  test('cannot add out of stock items to cart', () async {
    cubit.loadPharmacyDetails('pharmacy_al_nour');
    await pumpEventQueue();

    final outOfStockItem = cubit.state.allItems[0].copyWith(
      quantity: 0,
      isAvailable: false,
    );

    final added = cubit.addToCart(outOfStockItem);
    expect(added, false);
    expect(cubit.state.cartItemCount, 0);
    expect(cubit.state.cartTotal, 0.0);
  });

  test('removing from cart updates total and clears when empty', () async {
    cubit.loadPharmacyDetails('pharmacy_al_nour');
    await pumpEventQueue();

    final panadol = cubit.state.allItems[0];
    cubit.addToCart(panadol);
    cubit.addToCart(panadol);
    expect(cubit.state.cart[panadol.id]?.quantity, 2);
    expect(cubit.state.cartTotal, 90.0);

    cubit.removeFromCart(panadol);
    expect(cubit.state.cart[panadol.id]?.quantity, 1);
    expect(cubit.state.cartTotal, 45.0);

    cubit.removeFromCart(panadol);
    expect(cubit.state.cart.containsKey(panadol.id), false);
    expect(cubit.state.cartItemCount, 0);
    expect(cubit.state.cartTotal, 0.0);
  });

  test(
    'setCartPreloadedForDemo sets exact cart state from screenshot',
    () async {
      cubit.loadPharmacyDetails('pharmacy_al_nour');
      await pumpEventQueue();

      cubit.setCartPreloadedForDemo();
      expect(cubit.state.cartItemCount, 2);
      expect(cubit.state.cartTotal, 76.0);
    },
  );
}

MedicineApiService _localMedicineApiService() {
  final catalog = generate120Medicines()
      .map(
        (item) => {
          'commercial_name_en': '${item.name} ${item.unitDescription}',
          'price_egp': item.price,
        },
      )
      .toList();
  return MedicineApiService(
    client: MockClient(
      (_) async => http.Response.bytes(utf8.encode(jsonEncode(catalog)), 200),
    ),
  );
}
