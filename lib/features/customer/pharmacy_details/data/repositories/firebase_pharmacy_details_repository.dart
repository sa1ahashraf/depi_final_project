import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/pharmacy_details_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_search/data/repositories/firebase_pharmacy_search_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/repositories/sample_medicines_data.dart';

class FirebasePharmacyDetailsRepository implements PharmacyDetailsRepository {
  final FirebaseFirestore _firestore;

  FirebasePharmacyDetailsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final PharmacyDetailModel defaultPharmacy = PharmacyDetailModel(
    id: 'pharmacy_al_nour',
    name: 'صيدلية النور',
    address: 'شارع النصر، أمام مستشفى المعادي، عمارة 24',
    rating: 4.8,
    distanceKm: 1.2,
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
  );

  static final List<PharmacyInventoryItemModel> defaultInventory =
      generate120Medicines();

  static PharmacyDetailModel getPharmacyById(String pharmacyId) {
    for (final p in FirebasePharmacySearchRepository.defaultPharmacies) {
      if (p.id == pharmacyId) return p;
    }
    return defaultPharmacy.copyWith(id: pharmacyId);
  }

  static List<PharmacyInventoryItemModel> getInventoryForPharmacy(
    String pharmacyId,
  ) {
    return const [];
  }

  @override
  Stream<PharmacyDetailModel> getPharmacyDetailsStream(String pharmacyId) async* {
    final initial = getPharmacyById(pharmacyId);
    yield initial;
    yield* _firestore
        .collection(FirestoreCollections.pharmacies)
        .doc(pharmacyId)
        .snapshots()
        .map((doc) {
          if (doc.exists && doc.data() != null) {
            return PharmacyDetailModel.fromMap(
              doc.data()!,
              documentId: doc.id,
            );
          }
          return initial;
        })
        .handleError((dynamic error) {
          return initial;
        });
  }

  @override
  Stream<List<PharmacyInventoryItemModel>> getPharmacyInventoryStream(
    String pharmacyId,
  ) async* {
    yield* _firestore
        .collection(FirestoreCollections.inventory)
        .where('pharmacyId', isEqualTo: pharmacyId)
        .where('publicVisible', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(
                (doc) => PharmacyInventoryItemModel.fromMap(
                  doc.data(),
                  documentId: doc.id,
                ),
              )
              .toList();
        });
  }

  @override
  Future<void> seedDefaultPharmacyData(String pharmacyId) async {
    throw UnsupportedError(
      'Demo pharmacy inventory cannot be seeded into the live database.',
    );
  }
}
