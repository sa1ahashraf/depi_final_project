import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/core/constants/firestore_fields.dart';
import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/models/order_model.dart';
import 'package:depi_final_project/core/serivice/firebase_service.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'package:depi_final_project/features/pharmacy/data/models/pharmacy_order_transitions.dart';
import 'package:depi_final_project/features/pharmacy/data/repositories/pharmacy_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebasePharmacyRepository implements PharmacyRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final MedicineApiService _medicineApiService;

  FirebasePharmacyRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    MedicineApiService? medicineApiService,
  }) : _firestore = firestore ?? FirebaseService.firestore,
       _auth = auth ?? FirebaseService.auth,
       _medicineApiService = medicineApiService ?? MedicineApiService();

  @override
  String? get currentPharmacyId => _auth.currentUser?.uid;

  String _requireAuthenticatedPharmacy(String pharmacyId) {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw const PharmacyRepositoryException(
        'انتهت الجلسة، يرجى تسجيل الدخول مرة أخرى.',
      );
    }
    if (pharmacyId.trim().isEmpty || uid != pharmacyId) {
      throw const PharmacyRepositoryException(
        'ليس لديك صلاحية إدارة بيانات صيدلية أخرى.',
      );
    }
    return uid;
  }

  @override
  Stream<PharmacyDetailModel?> watchPharmacyProfile(String pharmacyId) {
    if (pharmacyId.trim().isEmpty) {
      return Stream.value(null);
    }
    return _firestore
        .collection(FirestoreCollections.pharmacies)
        .doc(pharmacyId)
        .snapshots()
        .map((doc) {
          final data = doc.data();
          if (!doc.exists || data == null) return null;
          return PharmacyDetailModel.fromMap(data, documentId: doc.id);
        });
  }

  @override
  Stream<List<OrderModel>> watchPharmacyOrders(String pharmacyId) {
    if (pharmacyId.trim().isEmpty) {
      return Stream.value(const []);
    }
    return _firestore
        .collection(FirestoreCollections.orders)
        .where(FirestoreFields.pharmacyId, isEqualTo: pharmacyId)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => OrderModel.fromMap(doc.data(), documentId: doc.id))
              .toList(growable: false);
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  @override
  Stream<List<PharmacyInventoryItemModel>> watchPharmacyInventory(
    String pharmacyId,
  ) {
    if (pharmacyId.trim().isEmpty) {
      return Stream.value(const []);
    }
    return _firestore
        .collection(FirestoreCollections.inventory)
        .where(FirestoreFields.pharmacyId, isEqualTo: pharmacyId)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map(
                (doc) => PharmacyInventoryItemModel.fromMap(
                  doc.data(),
                  documentId: doc.id,
                ),
              )
              .toList(growable: false);
          items.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
          return items;
        });
  }

  @override
  Future<void> updateOrderStatus({
    required String pharmacyId,
    required String orderId,
    required OrderStatus nextStatus,
    String? rejectionReason,
  }) async {
    final uid = _requireAuthenticatedPharmacy(pharmacyId);
    final trimmedReason = rejectionReason?.trim();
    if (nextStatus == OrderStatus.rejected &&
        (trimmedReason == null || trimmedReason.isEmpty)) {
      throw const PharmacyRepositoryException(
        'يرجى توضيح سبب رفض الطلب قبل المتابعة.',
      );
    }

    final orderRef = _firestore
        .collection(FirestoreCollections.orders)
        .doc(orderId);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(orderRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) {
          throw const PharmacyRepositoryException('لم يتم العثور على الطلب.');
        }

        final order = OrderModel.fromMap(data, documentId: snapshot.id);
        if (order.pharmacyId != uid) {
          throw const PharmacyRepositoryException(
            'ليس لديك صلاحية تعديل هذا الطلب.',
          );
        }

        if (!PharmacyOrderTransitions.canTransition(order.status, nextStatus)) {
          throw PharmacyRepositoryException(
            'لا يمكن تغيير حالة الطلب من "${order.status.value}" إلى "${nextStatus.value}".',
          );
        }

        if (nextStatus == OrderStatus.rejected) {
          final blockedReason = PharmacyOrderTransitions.rejectionBlockedReason(
            order,
          );
          if (blockedReason != null) {
            throw PharmacyRepositoryException(blockedReason);
          }
        }

        final updateData = <String, dynamic>{
          FirestoreFields.status: nextStatus.value,
          FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
        };
        if (nextStatus == OrderStatus.rejected) {
          updateData[FirestoreFields.rejectionReason] = trimmedReason;
        }
        transaction.update(orderRef, updateData);
      });
    } on PharmacyRepositoryException {
      rethrow;
    } on FirebaseException catch (error) {
      throw PharmacyRepositoryException(_mapFirebaseError(error));
    }
  }

  @override
  Future<void> addInventoryItem({
    required String pharmacyId,
    required PharmacyInventoryItemModel item,
  }) async {
    final uid = _requireAuthenticatedPharmacy(pharmacyId);
    _validateInventoryFields(
      name: item.name,
      price: item.price,
      quantity: item.quantity,
      reservedQuantity: 0,
    );

    try {
      final existingSnapshot = await _firestore
          .collection(FirestoreCollections.inventory)
          .where(FirestoreFields.pharmacyId, isEqualTo: uid)
          .get();

      final normalizedNewName = item.name.trim().toLowerCase();
      final duplicate = existingSnapshot.docs.any((doc) {
        final data = doc.data();
        final existingMedicineId =
            (data[FirestoreFields.medicineId] as String? ?? '').trim();
        final existingName =
            (data['name'] as String? ??
                    data[FirestoreFields.medicineName] as String? ??
                    '')
                .trim()
                .toLowerCase();
        if (item.medicineId.trim().isNotEmpty &&
            existingMedicineId == item.medicineId.trim()) {
          return true;
        }
        return existingName == normalizedNewName;
      });
      if (duplicate) {
        throw const PharmacyRepositoryException(
          'هذا الدواء مسجل بالفعل في مخزون صيدليتك. يمكنك تعديل سعره أو كميته.',
        );
      }

      final docRef = _firestore
          .collection(FirestoreCollections.inventory)
          .doc();
      final medicineId = item.medicineId.trim().isEmpty
          ? docRef.id
          : item.medicineId.trim();

      await docRef.set({
        FirestoreFields.pharmacyId: uid,
        FirestoreFields.medicineId: medicineId,
        'name': item.name.trim(),
        FirestoreFields.genericName: item.genericName.trim(),
        FirestoreFields.description: item.description.trim(),
        FirestoreFields.category: item.category.trim().isEmpty
            ? 'جميع الأدوية'
            : item.category.trim(),
        FirestoreFields.price: item.price,
        'priceVerified': item.priceVerified,
        FirestoreFields.quantity: item.quantity,
        FirestoreFields.reservedQuantity: 0,
        'unitDescription': item.unitDescription.trim().isEmpty
            ? 'عبوة'
            : item.unitDescription.trim(),
        FirestoreFields.form: item.form.value,
        'iconType': item.iconType.name,
        FirestoreFields.isAvailable: item.isAvailable && item.quantity > 0,
        FirestoreFields.publicVisible: item.publicVisible,
        FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
      });
    } on PharmacyRepositoryException {
      rethrow;
    } on FirebaseException catch (error) {
      throw PharmacyRepositoryException(_mapFirebaseError(error));
    }
  }

  @override
  Future<void> updateInventoryItem({
    required String pharmacyId,
    required PharmacyInventoryItemModel item,
  }) async {
    final uid = _requireAuthenticatedPharmacy(pharmacyId);
    if (item.id.trim().isEmpty) {
      throw const PharmacyRepositoryException('معرف الصنف غير صالح.');
    }

    final docRef = _firestore
        .collection(FirestoreCollections.inventory)
        .doc(item.id);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) {
          throw const PharmacyRepositoryException(
            'لم يتم العثور على هذا الدواء في المخزون.',
          );
        }
        if (data[FirestoreFields.pharmacyId] != uid) {
          throw const PharmacyRepositoryException(
            'ليس لديك صلاحية تعديل مخزون صيدلية أخرى.',
          );
        }

        final serverReserved =
            (data[FirestoreFields.reservedQuantity] as num?)?.toInt() ?? 0;
        _validateInventoryFields(
          name: item.name,
          price: item.price,
          quantity: item.quantity,
          reservedQuantity: serverReserved,
        );

        final effectiveAvailable =
            item.isAvailable && item.quantity > serverReserved;

        transaction.update(docRef, {
          FirestoreFields.pharmacyId: uid,
          FirestoreFields.medicineId: item.medicineId.trim().isEmpty
              ? (data[FirestoreFields.medicineId] as String? ?? docRef.id)
              : item.medicineId.trim(),
          'name': item.name.trim(),
          FirestoreFields.genericName: item.genericName.trim(),
          FirestoreFields.description: item.description.trim(),
          FirestoreFields.category: item.category.trim().isEmpty
              ? 'جميع الأدوية'
              : item.category.trim(),
          FirestoreFields.price: item.price,
          'priceVerified': item.priceVerified,
          FirestoreFields.quantity: item.quantity,
          FirestoreFields.reservedQuantity: serverReserved,
          'unitDescription': item.unitDescription.trim().isEmpty
              ? 'عبوة'
              : item.unitDescription.trim(),
          FirestoreFields.form: item.form.value,
          'iconType': item.iconType.name,
          FirestoreFields.isAvailable: effectiveAvailable,
          FirestoreFields.publicVisible: item.publicVisible,
          FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
        });
      });
    } on PharmacyRepositoryException {
      rethrow;
    } on FirebaseException catch (error) {
      throw PharmacyRepositoryException(_mapFirebaseError(error));
    }
  }

  @override
  Future<void> updateInventoryStockAndPrice({
    required String pharmacyId,
    required String itemId,
    required double price,
    required int quantity,
    bool? isAvailable,
    bool? publicVisible,
  }) async {
    final uid = _requireAuthenticatedPharmacy(pharmacyId);
    final docRef = _firestore
        .collection(FirestoreCollections.inventory)
        .doc(itemId);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) {
          throw const PharmacyRepositoryException(
            'لم يتم العثور على هذا الدواء في المخزون.',
          );
        }
        if (data[FirestoreFields.pharmacyId] != uid) {
          throw const PharmacyRepositoryException(
            'ليس لديك صلاحية تعديل مخزون صيدلية أخرى.',
          );
        }

        final serverReserved =
            (data[FirestoreFields.reservedQuantity] as num?)?.toInt() ?? 0;
        _validateInventoryFields(
          name: data['name'] as String? ?? 'medicine',
          price: price,
          quantity: quantity,
          reservedQuantity: serverReserved,
        );

        final currentAvailable = data[FirestoreFields.isAvailable] as bool?;
        final desiredAvailable = isAvailable ?? currentAvailable ?? true;
        final effectiveAvailable =
            desiredAvailable && quantity > serverReserved;

        transaction.update(docRef, {
          FirestoreFields.pharmacyId: uid,
          FirestoreFields.price: price,
          FirestoreFields.quantity: quantity,
          FirestoreFields.reservedQuantity: serverReserved,
          FirestoreFields.isAvailable: effectiveAvailable,
          FirestoreFields.publicVisible: ?publicVisible,
          FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
        });
      });
    } on PharmacyRepositoryException {
      rethrow;
    } on FirebaseException catch (error) {
      throw PharmacyRepositoryException(_mapFirebaseError(error));
    }
  }

  @override
  Future<void> deleteInventoryItem({
    required String pharmacyId,
    required String itemId,
  }) async {
    final uid = _requireAuthenticatedPharmacy(pharmacyId);
    final docRef = _firestore
        .collection(FirestoreCollections.inventory)
        .doc(itemId);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        final data = snapshot.data();
        if (!snapshot.exists || data == null) {
          throw const PharmacyRepositoryException(
            'هذا الصنف غير موجود أو تم حذفه مسبقاً.',
          );
        }
        if (data[FirestoreFields.pharmacyId] != uid) {
          throw const PharmacyRepositoryException(
            'ليس لديك صلاحية حذف مخزون صيدلية أخرى.',
          );
        }
        final reserved =
            (data[FirestoreFields.reservedQuantity] as num?)?.toInt() ?? 0;
        if (reserved > 0) {
          throw PharmacyRepositoryException(
            'لا يمكن حذف هذا الدواء لأن هناك $reserved عبوة محجوزة لطلبات جارية.',
          );
        }
        transaction.delete(docRef);
      });
    } on PharmacyRepositoryException {
      rethrow;
    } on FirebaseException catch (error) {
      throw PharmacyRepositoryException(_mapFirebaseError(error));
    }
  }

  @override
  Future<void> updatePharmacyAvailability({
    required String pharmacyId,
    required bool isOpen,
  }) async {
    final uid = _requireAuthenticatedPharmacy(pharmacyId);
    try {
      await _firestore
          .collection(FirestoreCollections.pharmacies)
          .doc(uid)
          .update({
            'isOpen': isOpen,
            FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
          });
    } on FirebaseException catch (error) {
      throw PharmacyRepositoryException(_mapFirebaseError(error));
    }
  }

  @override
  Future<void> updatePharmacyProfile({
    required String pharmacyId,
    required String name,
    required String phone,
    required String address,
    required String deliveryTime,
  }) async {
    final uid = _requireAuthenticatedPharmacy(pharmacyId);
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanAddress = address.trim();
    final cleanDeliveryTime = deliveryTime.trim();

    if (cleanName.isEmpty || cleanPhone.isEmpty || cleanAddress.isEmpty) {
      throw const PharmacyRepositoryException(
        'اسم الصيدلية والهاتف والعنوان حقول مطلوبة.',
      );
    }

    try {
      await _firestore
          .collection(FirestoreCollections.pharmacies)
          .doc(uid)
          .update({
            FirestoreFields.name: cleanName,
            FirestoreFields.phone: cleanPhone,
            FirestoreFields.address: cleanAddress,
            'deliveryTime': cleanDeliveryTime.isEmpty
                ? '20-30 دقيقة'
                : cleanDeliveryTime,
            FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
          });
    } on FirebaseException catch (error) {
      throw PharmacyRepositoryException(_mapFirebaseError(error));
    }
  }

  @override
  Future<List<PharmacyInventoryItemModel>> searchCatalogMedicines(
    String query, {
    required String pharmacyId,
  }) async {
    try {
      return await _medicineApiService.searchMedicinesFromApi(
        query,
        pharmacyId: pharmacyId,
      );
    } on MedicineApiException catch (error) {
      throw PharmacyRepositoryException(error.message);
    } catch (_) {
      throw const PharmacyRepositoryException(
        'تعذر البحث في كتالوج الأدوية حالياً.',
      );
    }
  }

  void _validateInventoryFields({
    required String name,
    required double price,
    required int quantity,
    required int reservedQuantity,
  }) {
    if (name.trim().isEmpty) {
      throw const PharmacyRepositoryException('اسم الدواء مطلوب.');
    }
    if (!price.isFinite || price <= 0) {
      throw const PharmacyRepositoryException(
        'يجب أن يكون سعر الدواء أكبر من صفر.',
      );
    }
    if (quantity < 0) {
      throw const PharmacyRepositoryException(
        'الكمية لا يمكن أن تكون قيمة سالبة.',
      );
    }
    if (quantity < reservedQuantity) {
      throw PharmacyRepositoryException(
        'لا يمكن تقليل الكمية الإجمالية عن الكمية المحجوزة للطلبات ($reservedQuantity).',
      );
    }
  }

  String _mapFirebaseError(FirebaseException error) {
    return switch (error.code) {
      'permission-denied' => 'ليس لديك صلاحية تنفيذ هذه العملية على الخادم.',
      'not-found' => 'البيانات المطلوبة غير موجودة.',
      'aborted' => 'حدث تحديث متزامن، يرجى إعادة المحاولة.',
      'unavailable' || 'deadline-exceeded' || 'network-request-failed' =>
        'تعذر الاتصال بالخادم، تحقق من الإنترنت وحاول مرة أخرى.',
      _ => 'تعذر إتمام العملية (${error.code}).',
    };
  }
}
