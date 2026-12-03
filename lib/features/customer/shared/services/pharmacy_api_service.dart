import 'dart:async';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';

/// Provides real-time polling inventory streams for API-backed pharmacies
/// instead of reading from Firebase Firestore.
class PharmacyApiService {
  static const Set<String> apiBackedPharmacyIds = {
    'pharmacy_el_ezaby',
    'pharmacy_seif',
  };

  static bool isApiBackedPharmacy(String pharmacyId) =>
      apiBackedPharmacyIds.contains(pharmacyId);

  List<PharmacyInventoryItemModel> fetchPharmacyInventorySnapshot(
    String pharmacyId, {
    int tick = 0,
  }) {
    final base = generate120Medicines();
    final now = DateTime.now();
    return List<PharmacyInventoryItemModel>.generate(base.length, (i) {
      final original = base[i];
      // Simulate subtle live stock & price refresh from pharmacy POS API
      final stockDelta = (tick + i) % 3;
      final liveQuantity = (original.quantity - stockDelta).clamp(0, 99);
      return original.copyWith(
        id: '${pharmacyId}_${original.id}',
        pharmacyId: pharmacyId,
        quantity: liveQuantity,
        isAvailable: liveQuantity > 0,
        updatedAt: now,
      );
    });
  }

  Stream<List<PharmacyInventoryItemModel>> watchApiPharmacyInventory(
    String pharmacyId, {
    Duration interval = const Duration(seconds: 15),
  }) async* {
    int tick = 0;
    yield fetchPharmacyInventorySnapshot(pharmacyId, tick: tick);
    await for (final _ in Stream<void>.periodic(interval)) {
      tick++;
      yield fetchPharmacyInventorySnapshot(pharmacyId, tick: tick);
    }
  }
}
