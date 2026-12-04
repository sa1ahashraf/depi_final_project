import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';

class FirebasePharmacyDetailsRepository implements PharmacyDetailsRepository {
  final FirebaseFirestore _firestore;

  FirebasePharmacyDetailsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final List<PharmacyInventoryItemModel> defaultInventory =
      generate120Medicines();

  static List<PharmacyInventoryItemModel> getInventoryForPharmacy(
    String pharmacyId,
  ) {
    return const [];
  }

  @override
  Stream<PharmacyDetailModel> getPharmacyDetailsStream(
    String pharmacyId,
  ) async* {
    yield* _firestore
        .collection(FirestoreCollections.pharmacies)
        .doc(pharmacyId)
        .snapshots()
        .map((doc) {
          final data = doc.data();
          if (!doc.exists || data == null) {
            throw StateError('Pharmacy $pharmacyId was not found.');
          }
          return PharmacyDetailModel.fromMap(data, documentId: doc.id);
        });
  }

  @override
  Stream<List<PharmacyInventoryItemModel>> getPharmacyInventoryStream(
    String pharmacyId,
  ) async* {
    final inventoryById = <String, PharmacyInventoryItemModel>{};
    var hasEmittedInitialSnapshot = false;
    await for (final snapshot
        in _firestore
            .collection(FirestoreCollections.inventory)
            .where('pharmacyId', isEqualTo: pharmacyId)
            .where('publicVisible', isEqualTo: true)
            .snapshots()) {
      final changes = snapshot.docChanges;
      if (hasEmittedInitialSnapshot && changes.isEmpty) continue;
      for (var index = 0; index < changes.length; index++) {
        final change = changes[index];
        if (change.type == DocumentChangeType.removed) {
          inventoryById.remove(change.doc.id);
        } else {
          final data = change.doc.data();
          if (data == null) {
            inventoryById.remove(change.doc.id);
          } else {
            inventoryById[change.doc.id] = PharmacyInventoryItemModel.fromMap(
              data,
              documentId: change.doc.id,
            );
          }
        }
        if (kIsWeb && index > 0 && index % 256 == 0) {
          await Future<void>.delayed(Duration.zero);
        }
      }
      hasEmittedInitialSnapshot = true;
      yield List<PharmacyInventoryItemModel>.unmodifiable(inventoryById.values);
    }
  }

  @override
  Future<void> seedDefaultPharmacyData(String pharmacyId) async {
    throw UnsupportedError(
      'Demo pharmacy inventory cannot be seeded into the live database.',
    );
  }
}
