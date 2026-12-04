import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/core/constants/firestore_fields.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';

import 'pharmacy_search_repository.dart';

class FirebasePharmacySearchRepository implements PharmacySearchRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth? firebaseAuth;

  FirebasePharmacySearchRepository({
    FirebaseFirestore? firestore,
    this.firebaseAuth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  static final List<PharmacyDetailModel> defaultPharmacies = [
    PharmacyDetailModel(
      id: 'pharmacy_al_amal',
      name: 'صيدلية الأمل الحديثة',
      address: 'تقاطع شارع 9 مع شارع دمشق، المعادي',
      rating: 4.9,
      distanceKm: 0.5,
      isOpen: true,
      isVerified: true,
      deliveryTime: '15-20 دقيقة',
      paymentMethods: const ['إكسترا باي InstaPay', 'دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_al_nour',
      name: 'صيدلية النور',
      address: 'شارع النصر، أمام مستشفى المعادي، عمارة 24',
      rating: 4.8,
      distanceKm: 0.8,
      isOpen: true,
      isVerified: true,
      deliveryTime: '20-30 دقيقة',
      paymentMethods: const [
        'إكسترا باي InstaPay',
        'فودافون كاش',
        'دفع عند الاستلام',
      ],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_el_ezaby',
      name: 'صيدليات العزبي',
      address: 'ميدان الحرية، دجلة، المعادي',
      rating: 4.7,
      distanceKm: 1.4,
      isOpen: true,
      isVerified: true,
      deliveryTime: '25-35 دقيقة',
      paymentMethods: const [
        'إكسترا باي InstaPay',
        'فودافون كاش',
        'دفع عند الاستلام',
      ],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_misr',
      name: 'صيدلية مصر',
      address: 'شارع اللاسلكي، المعادي الجديدة',
      rating: 4.6,
      distanceKm: 1.9,
      isOpen: true,
      isVerified: true,
      deliveryTime: '30-40 دقيقة',
      paymentMethods: const ['فودافون كاش', 'دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_seif',
      name: 'صيدليات سيف',
      address: 'كورنيش المعادي، بجوار أبراج عثمان',
      rating: 4.8,
      distanceKm: 2.3,
      isOpen: true,
      isVerified: true,
      deliveryTime: '20-30 دقيقة',
      paymentMethods: const [
        'إكسترا باي InstaPay',
        'فودافون كاش',
        'دفع عند الاستلام',
      ],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_19011',
      name: 'صيدلية 19011',
      address: 'أوتوستراد المعادي، صقر قريش',
      rating: 4.5,
      distanceKm: 3.1,
      isOpen: false, // Closed for testing open-only filter
      isVerified: false, // Unverified for testing verified-only filter
      deliveryTime: '35-45 دقيقة',
      paymentMethods: const ['دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
  ];

  static Map<String, List<PharmacyInventoryItemModel>>
  generateMultiPharmacyInventory() {
    final medicines = generate120Medicines();
    return {
      for (final pharmacy in defaultPharmacies)
        pharmacy.id: medicines.map((medicine) {
          final quantity =
              pharmacy.id == 'pharmacy_19011' &&
                  medicine.name == 'Panadol Extra'
              ? 0
              : medicine.quantity;
          return medicine.copyWith(
            id: '${pharmacy.id}_${medicine.id}',
            pharmacyId: pharmacy.id,
            quantity: quantity,
            isAvailable: quantity > 0,
          );
        }).toList(),
    };
  }

  @override
  Stream<List<PharmacyDetailModel>> getPharmaciesStream() async* {
    final pharmaciesById = <String, PharmacyDetailModel>{};
    var hasEmittedInitialSnapshot = false;
    try {
      await for (final snapshot
          in _firestore
              .collection(FirestoreCollections.pharmacies)
              .where(FirestoreFields.isActive, isEqualTo: true)
              .snapshots()) {
        final changes = snapshot.docChanges;
        if (hasEmittedInitialSnapshot && changes.isEmpty) continue;
        for (var index = 0; index < changes.length; index++) {
          final change = changes[index];
          if (change.type == DocumentChangeType.removed) {
            pharmaciesById.remove(change.doc.id);
          } else {
            final data = change.doc.data();
            if (data == null) {
              pharmaciesById.remove(change.doc.id);
            } else {
              pharmaciesById[change.doc.id] = PharmacyDetailModel.fromMap(
                data,
                documentId: change.doc.id,
              );
            }
          }
          await _yieldToWeb(index);
        }
        hasEmittedInitialSnapshot = true;
        yield List.unmodifiable(pharmaciesById.values);
      }
    } on FirebaseException catch (error) {
      if (!_isExpectedSignOutPermissionDenied(error)) rethrow;
    }
  }

  @override
  Stream<List<PharmacyInventoryItemModel>> getAllInventoriesStream() async* {
    final inventoryById = <String, PharmacyInventoryItemModel>{};
    var hasEmittedInitialSnapshot = false;
    try {
      await for (final snapshot
          in _firestore
              .collection(FirestoreCollections.inventory)
              .where(FirestoreFields.publicVisible, isEqualTo: true)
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
          await _yieldToWeb(index);
        }
        hasEmittedInitialSnapshot = true;
        yield List.unmodifiable(inventoryById.values);
      }
    } on FirebaseException catch (error) {
      if (!_isExpectedSignOutPermissionDenied(error)) rethrow;
    }
  }

  bool _isExpectedSignOutPermissionDenied(FirebaseException error) {
    if (error.code != 'permission-denied') return false;
    final auth = firebaseAuth ?? _tryGetFirebaseAuth();
    return auth != null && auth.currentUser == null;
  }

  FirebaseAuth? _tryGetFirebaseAuth() {
    try {
      return FirebaseAuth.instance;
    } on FirebaseException {
      return null;
    }
  }

  @override
  Future<List<PharmacyDetailModel>> getPharmacies() async {
    final snapshot = await _firestore
        .collection(FirestoreCollections.pharmacies)
        .where(FirestoreFields.isActive, isEqualTo: true)
        .get();
    return snapshot.docs
        .map(
          (doc) => PharmacyDetailModel.fromMap(doc.data(), documentId: doc.id),
        )
        .toList();
  }

  @override
  Future<List<PharmacyInventoryItemModel>> getInventoryForPharmacy(
    String pharmacyId,
  ) async {
    final snapshot = await _firestore
        .collection(FirestoreCollections.inventory)
        .where('pharmacyId', isEqualTo: pharmacyId)
        .where(FirestoreFields.publicVisible, isEqualTo: true)
        .get();
    return snapshot.docs
        .map(
          (doc) => PharmacyInventoryItemModel.fromMap(
            doc.data(),
            documentId: doc.id,
          ),
        )
        .toList();
  }

  static Future<void> _yieldToWeb(int index) async {
    if (kIsWeb && index > 0 && index % 256 == 0) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}
