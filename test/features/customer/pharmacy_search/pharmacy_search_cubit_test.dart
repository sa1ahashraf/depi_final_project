import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/models/pharmacy_sort_option.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/models/pharmacy_search_bounds.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/models/search_filter_options.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/repositories/firebase_pharmacy_search_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/repositories/pharmacy_search_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/logic/cubits/pharmacy_search_cubit.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/logic/cubits/pharmacy_search_state.dart';

class MockPharmacySearchRepository implements PharmacySearchRepository {
  final List<PharmacyDetailModel>? pharmacies;
  final List<PharmacyInventoryItemModel>? inventories;
  final bool emitInventories;
  Object? pharmaciesError;

  MockPharmacySearchRepository({
    this.pharmacies,
    this.inventories,
    this.emitInventories = true,
  });

  @override
  Stream<List<PharmacyDetailModel>> getPharmaciesStream(
    PharmacySearchBounds bounds,
  ) async* {
    if (pharmaciesError != null) {
      yield* Stream<List<PharmacyDetailModel>>.error(pharmaciesError!);
    }
    yield pharmacies ?? FirebasePharmacySearchRepository.defaultPharmacies;
  }

  @override
  Stream<List<PharmacyInventoryItemModel>> getInventoryForPharmaciesStream(
    List<String> pharmacyIds,
  ) async* {
    if (!emitInventories) return;
    if (inventories != null) {
      yield inventories!
          .where((item) => pharmacyIds.contains(item.pharmacyId))
          .toList();
      return;
    }
    final multiInventory =
        FirebasePharmacySearchRepository.generateMultiPharmacyInventory();
    yield pharmacyIds
        .expand(
          (id) => multiInventory[id] ?? const <PharmacyInventoryItemModel>[],
        )
        .toList();
  }

  @override
  Future<PharmacyDetailModel?> getPharmacyById(String pharmacyId) async {
    for (final pharmacy
        in pharmacies ?? FirebasePharmacySearchRepository.defaultPharmacies) {
      if (pharmacy.id == pharmacyId) return pharmacy;
    }
    return null;
  }

  @override
  Future<List<PharmacyInventoryItemModel>> getInventoryForPharmacy(
    String pharmacyId,
  ) async {
    if (inventories != null) {
      return inventories!
          .where((item) => item.pharmacyId == pharmacyId)
          .toList();
    }
    final multiInventory =
        FirebasePharmacySearchRepository.generateMultiPharmacyInventory();
    return multiInventory[pharmacyId] ?? [];
  }
}

void main() {
  late MockPharmacySearchRepository repository;
  late PharmacySearchCubit cubit;

  setUp(() {
    repository = MockPharmacySearchRepository();
    cubit = PharmacySearchCubit(repository: repository, useDemoData: true);
    cubit.updateUserCoordinates(29.96, 31.256);
  });

  tearDown(() {
    cubit.close();
  });

  test('pharmacy results require an actual user location', () {
    final withoutLocation = PharmacySearchCubit(
      repository: repository,
      useDemoData: true,
    );
    addTearDown(withoutLocation.close);
    expect(withoutLocation.state.userLatitude, isNull);
    expect(withoutLocation.state.results, isEmpty);
  });

  test(
    'Firestore query errors are logged and shown as an Arabic message',
    () async {
      repository.pharmaciesError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'failed-precondition',
        message: 'The query requires an index.',
      );

      cubit.loadData();
      await pumpEventQueue();

      expect(cubit.state.status, PharmacySearchStatus.error);
      expect(
        cubit.state.errorMessage,
        'تعذر تحميل الصيدليات القريبة. يرجى المحاولة مرة أخرى لاحقاً.',
      );
      expect(cubit.state.errorMessage, isNot(contains('failed-precondition')));
    },
  );

  test('sorting by highestRating orders pharmacies correctly', () {
    cubit.updateSortOption(PharmacySortOption.highestRating);
    expect(cubit.state.sortOption, PharmacySortOption.highestRating);

    // First should be Al-Amal (4.9 rating)
    expect(cubit.state.results.first.pharmacy.rating, 4.9);
    for (int i = 0; i < cubit.state.results.length - 1; i++) {
      expect(
        cubit.state.results[i].pharmacy.rating >=
            cubit.state.results[i + 1].pharmacy.rating,
        true,
      );
    }
  });

  test('sorting by fastestDelivery orders pharmacies by delivery time', () {
    cubit.updateSortOption(PharmacySortOption.fastestDelivery);
    expect(cubit.state.sortOption, PharmacySortOption.fastestDelivery);

    for (int i = 0; i < cubit.state.results.length - 1; i++) {
      expect(
        cubit.state.results[i].deliveryMinutes <=
            cubit.state.results[i + 1].deliveryMinutes,
        true,
      );
    }
  });

  test('search query finds medicine across all pharmacies', () {
    cubit.updateSearchQuery('Panadol');
    expect(cubit.state.searchQuery, 'Panadol');
    expect(cubit.state.results.isNotEmpty, true);

    for (final result in cubit.state.results) {
      expect(
        result.matchedMedicines.any((m) => m.name.contains('Panadol')),
        true,
      );
    }

    cubit.clearSearch();
    expect(cubit.state.searchQuery, '');
  });

  test('search query verifies medicine is in stock and excludes out of stock pharmacies', () {
    // Panadol Extra is out of stock in pharmacy_19011 (quantity: 0)
    cubit.updateSearchQuery('Panadol Extra');

    // Should return pharmacies where it IS in stock
    expect(cubit.state.results.isNotEmpty, true);
    final pharmacyIds = cubit.state.results.map((r) => r.pharmacy.id).toList();

    // pharmacy_19011 must NOT be in the results
    expect(pharmacyIds.contains('pharmacy_19011'), false);

    // All returned pharmacies must actually have Panadol Extra in stock
    for (final result in cubit.state.results) {
      final extraMed = result.matchedMedicines.firstWhere(
        (m) => m.name.contains('Panadol Extra'),
      );
      expect(extraMed.isAvailable && extraMed.quantity > 0, true);
    }
  });

  test('searching medicine family excludes out of stock items from matchedMedicines', () {
    cubit.updateSearchQuery('Panadol');

    // pharmacy_19011 has other Panadols in stock (Advance, Joint), so it is present
    final ph19011Result = cubit.state.results.firstWhere(
      (r) => r.pharmacy.id == 'pharmacy_19011',
    );

    // BUT Panadol Extra must NOT be in its matchedMedicines because it is out of stock (0)
    expect(
      ph19011Result.matchedMedicines.any((m) => m.name == 'Panadol Extra'),
      false,
    );
    // Other available Panadols are present
    expect(
      ph19011Result.matchedMedicines.any((m) => m.name.contains('Panadol')),
      true,
    );
  });

  test('openOnly filter excludes closed pharmacies', () {
    final beforeCount = cubit.state.results.length;
    cubit.updateFilters(const SearchFilterOptions(openOnly: true));

    expect(cubit.state.results.length < beforeCount, true);
    for (final result in cubit.state.results) {
      expect(result.pharmacy.isOpen, true);
    }
  });

  test('verifiedOnly filter excludes unverified pharmacies', () {
    cubit.updateFilters(const SearchFilterOptions(verifiedOnly: true));
    for (final result in cubit.state.results) {
      expect(result.pharmacy.isVerified, true);
    }
  });

  test('fastDeliveryOnly filter limits to pharmacies under 30 minutes', () {
    cubit.updateFilters(const SearchFilterOptions(fastDeliveryOnly: true));
    for (final result in cubit.state.results) {
      expect(result.deliveryMinutes <= 30, true);
    }
  });

  test('resetFilters restores initial state', () {
    cubit.updateFilters(
      const SearchFilterOptions(openOnly: true, fastDeliveryOnly: true),
    );
    expect(cubit.state.filters.activeCount, 2);

    cubit.resetFilters();
    expect(cubit.state.filters.activeCount, 0);
  });

  test('Haversine distance uses latitude and longitude in degrees', () {
    expect(
      PharmacySearchCubit.calculateDistanceKm(0, 0, 0, 1),
      closeTo(111.195, 0.01),
    );
  });

  test('search keeps only valid pharmacies within 15 km', () async {
    final base = FirebasePharmacySearchRepository.defaultPharmacies;
    final geoRepository = MockPharmacySearchRepository(
      pharmacies: [
        base[0].copyWith(latitude: 30, longitude: 31),
        base[1].copyWith(latitude: 30.01, longitude: 31),
        base[2].copyWith(latitude: 30.2, longitude: 31),
        base[3].copyWith(latitude: double.nan, longitude: double.nan),
      ],
      emitInventories: false,
    );
    final geoCubit = PharmacySearchCubit(repository: geoRepository);
    addTearDown(geoCubit.close);
    geoCubit.updateUserCoordinates(30, 31);
    geoCubit.loadData();
    await Future<void>.delayed(Duration.zero);

    expect(geoCubit.state.results.length, 2);
    expect(
      geoCubit.state.results.every(
        (result) =>
            result.pharmacy.distanceKm.isFinite &&
            result.pharmacy.distanceKm <= 15,
      ),
      isTrue,
    );
    expect(
      geoCubit.state.results.every(
        (result) => result.pharmacy.hasValidCoordinates,
      ),
      isTrue,
    );
  });
}
