import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/core/constants/firestore_fields.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';

import '../models/pharmacy_search_bounds.dart';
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
      latitude: 29.960,
      longitude: 31.256,
      rating: 4.9,
      distanceKm: 0.5,
      isOpen: true,
      isVerified: true,
      deliveryTime: '15-20 دقيقة',
      paymentMethods: const ['دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_al_nour',
      name: 'صيدلية النور',
      address: 'شارع النصر، أمام مستشفى المعادي، عمارة 24',
      latitude: 29.970,
      longitude: 31.257,
      rating: 4.8,
      distanceKm: 0.8,
      isOpen: true,
      isVerified: true,
      deliveryTime: '20-30 دقيقة',
      paymentMethods: const ['دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_el_ezaby',
      name: 'صيدليات العزبي',
      address: 'ميدان الحرية، دجلة، المعادي',
      latitude: 29.980,
      longitude: 31.250,
      rating: 4.7,
      distanceKm: 1.4,
      isOpen: true,
      isVerified: true,
      deliveryTime: '25-35 دقيقة',
      paymentMethods: const ['دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_misr',
      name: 'صيدلية مصر',
      address: 'شارع اللاسلكي، المعادي الجديدة',
      latitude: 29.990,
      longitude: 31.260,
      rating: 4.6,
      distanceKm: 1.9,
      isOpen: true,
      isVerified: true,
      deliveryTime: '30-40 دقيقة',
      paymentMethods: const ['دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_seif',
      name: 'صيدليات سيف',
      address: 'كورنيش المعادي، بجوار أبراج عثمان',
      latitude: 29.950,
      longitude: 31.230,
      rating: 4.8,
      distanceKm: 2.3,
      isOpen: true,
      isVerified: true,
      deliveryTime: '20-30 دقيقة',
      paymentMethods: const ['دفع عند الاستلام'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
    PharmacyDetailModel(
      id: 'pharmacy_19011',
      name: 'صيدلية 19011',
      address: 'أوتوستراد المعادي، صقر قريش',
      latitude: 30.000,
      longitude: 31.250,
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
  Stream<List<PharmacyDetailModel>> getPharmaciesStream(
    PharmacySearchBounds bounds,
  ) async* {
    try {
      await for (final snapshot
          in _firestore
              .collection(FirestoreCollections.pharmacies)
              .where(FirestoreFields.isActive, isEqualTo: true)
              .where(
                'location.latitude',
                isGreaterThanOrEqualTo: bounds.minLatitude,
              )
              .where(
                'location.latitude',
                isLessThanOrEqualTo: bounds.maxLatitude,
              )
              .where(
                'location.longitude',
                isGreaterThanOrEqualTo: bounds.minLongitude,
              )
              .where(
                'location.longitude',
                isLessThanOrEqualTo: bounds.maxLongitude,
              )
              .snapshots()) {
        yield snapshot.docs
            .map(
              (doc) =>
                  PharmacyDetailModel.fromMap(doc.data(), documentId: doc.id),
            )
            .toList(growable: false);
      }
    } on FirebaseException catch (error) {
      if (!_isExpectedSignOutPermissionDenied(error)) rethrow;
    }
  }

  @override
  Stream<List<PharmacyInventoryItemModel>> getInventoryForPharmaciesStream(
    List<String> pharmacyIds,
  ) {
    final ids = pharmacyIds.toSet().where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return Stream.value(const []);

    final inventoryByPharmacy =
        <String, Map<String, PharmacyInventoryItemModel>>{};
    final subscriptions =
        <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
    late final StreamController<List<PharmacyInventoryItemModel>> controller;
    controller = StreamController(
      onListen: () {
        for (final pharmacyId in ids) {
          final subscription = _firestore
              .collection(FirestoreCollections.inventory)
              .where('pharmacyId', isEqualTo: pharmacyId)
              .where(FirestoreFields.publicVisible, isEqualTo: true)
              .snapshots()
              .listen(
                (snapshot) {
                  inventoryByPharmacy[pharmacyId] = {
                    for (final doc in snapshot.docs)
                      doc.id: PharmacyInventoryItemModel.fromMap(
                        doc.data(),
                        documentId: doc.id,
                      ),
                  };
                  controller.add(
                    inventoryByPharmacy.values
                        .expand((items) => items.values)
                        .toList(growable: false),
                  );
                },
                onError: (Object error, StackTrace stackTrace) {
                  if (error is FirebaseException &&
                      _isExpectedSignOutPermissionDenied(error)) {
                    return;
                  }
                  controller.addError(error, stackTrace);
                },
              );
          subscriptions.add(subscription);
        }
      },
      onCancel: () async {
        await Future.wait(
          subscriptions.map((subscription) => subscription.cancel()),
        );
      },
    );
    return controller.stream;
  }

  @override
  Future<PharmacyDetailModel?> getPharmacyById(String pharmacyId) async {
    final snapshot = await _firestore
        .collection(FirestoreCollections.pharmacies)
        .doc(pharmacyId)
        .get();
    if (!snapshot.exists) return null;
    return PharmacyDetailModel.fromMap(
      snapshot.data()!,
      documentId: snapshot.id,
    );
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
}
