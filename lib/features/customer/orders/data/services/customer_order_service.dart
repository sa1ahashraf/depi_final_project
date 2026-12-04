import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/core/constants/firestore_fields.dart';

class CustomerOrderServiceException implements Exception {
  final String message;

  const CustomerOrderServiceException(this.message);

  @override
  String toString() => message;
}

class CustomerOrderService {
  static const double defaultDeliveryFeePerPharmacy = 15.0;

  final FirebaseFunctions? _functionsOverride;
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseAuth? _authOverride;
  final String? _customerIdOverride;

  CustomerOrderService({
    FirebaseFunctions? functions,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    String? customerId,
  }) : _functionsOverride = functions,
       _firestoreOverride = firestore,
       _authOverride = auth,
       _customerIdOverride = customerId;

  FirebaseFunctions get _functions =>
      _functionsOverride ??
      FirebaseFunctions.instanceFor(region: 'us-central1');

  String _functionErrorMessage(FirebaseFunctionsException error) {
    final message = error.message?.trim();
    if (message != null && message.isNotEmpty) return message;
    return 'تعذر إتمام العملية على الخادم (${error.code}).';
  }

  String _firestoreErrorMessage(FirebaseException error) {
    debugPrint('Saving customer order request failed: $error');
    return switch (error.code) {
      'unauthenticated' => 'يرجى تسجيل الدخول لإرسال الطلب.',
      'permission-denied' =>
        'تعذر حفظ الطلب. تحقق من صلاحيات الحساب وحاول مرة أخرى.',
      'unavailable' || 'deadline-exceeded' =>
        'الخدمة غير متاحة مؤقتاً. يرجى المحاولة لاحقاً.',
      _ => 'تعذر حفظ الطلب في الوقت الحالي. يرجى المحاولة مرة أخرى.',
    };
  }

  Future<List<String>> submitCashOnDeliveryRequests({
    required int expectedAmountCents,
    required List<Map<String, Object?>> items,
    required Map<String, Object?> deliveryAddress,
    required double deliveryFeePerPharmacy,
  }) async {
    try {
      final customerId =
          _customerIdOverride ?? _authOverride?.currentUser?.uid ??
          FirebaseAuth.instance.currentUser?.uid;
      if (customerId == null || customerId.isEmpty) {
        throw const CustomerOrderServiceException(
          'يرجى تسجيل الدخول لإرسال الطلب.',
        );
      }
      if (items.isEmpty || items.length > 50) {
        throw const CustomerOrderServiceException(
          'قائمة الأدوية غير صالحة. راجع السلة وحاول مرة أخرى.',
        );
      }
      if (!deliveryFeePerPharmacy.isFinite ||
          deliveryFeePerPharmacy < 0 ||
          deliveryFeePerPharmacy > 1000) {
        throw const CustomerOrderServiceException(
          'رسوم التوصيل غير صالحة.',
        );
      }

      final groupedItems = <String, List<Map<String, Object?>>>{};
      var calculatedAmountCents = 0;
      for (final item in items) {
        final pharmacyId = _requiredString(
          item['pharmacyId'],
          maxLength: 150,
        );
        final inventoryId = _requiredString(
          item['inventoryId'],
          maxLength: 150,
        );
        final medicineId = _requiredString(
          item['medicineId'],
          maxLength: 150,
        );
        final medicineName = _requiredString(
          item['medicineName'],
          maxLength: 200,
        );
        final strength = _requiredString(item['strength'], maxLength: 100);
        final quantity = item['quantity'];
        final price = item['unitPrice'];
        if (inventoryId.contains('/') ||
            pharmacyId.contains('/') ||
            quantity is! int ||
            quantity < 1 ||
            quantity > 50 ||
            price is! num ||
            !price.isFinite ||
            price <= 0 ||
            price > 1000000) {
          throw const CustomerOrderServiceException(
            'بيانات أحد الأدوية غير صالحة. راجع السلة وحاول مرة أخرى.',
          );
        }

        final unitPriceCents = (price * 100).round();
        if (unitPriceCents <= 0) {
          throw const CustomerOrderServiceException(
            'سعر أحد الأدوية غير صالح. راجع السلة وحاول مرة أخرى.',
          );
        }
        final subtotalCents = unitPriceCents * quantity;
        calculatedAmountCents += subtotalCents;
        groupedItems.putIfAbsent(pharmacyId, () => []).add({
          'inventoryId': inventoryId,
          FirestoreFields.medicineId: medicineId,
          'pharmacyId': pharmacyId,
          FirestoreFields.medicineName: medicineName,
          FirestoreFields.strength: strength,
          FirestoreFields.quantity: quantity,
          FirestoreFields.unitPrice: unitPriceCents / 100,
          FirestoreFields.subtotal: subtotalCents / 100,
        });
      }
      calculatedAmountCents +=
          groupedItems.length *
          (deliveryFeePerPharmacy * 100).round();
      if (calculatedAmountCents > 100000000 ||
          calculatedAmountCents != expectedAmountCents) {
        throw const CustomerOrderServiceException(
          'تغير إجمالي السلة. راجع الأسعار وحاول إرسال الطلب مرة أخرى.',
        );
      }

      final address = _cleanDeliveryAddress(deliveryAddress);
      final firestore = _firestoreOverride ?? FirebaseFirestore.instance;
      final batch = firestore.batch();
      final orderIds = <String>[];
      for (final entry in groupedItems.entries) {
        final orderRef = firestore
            .collection(FirestoreCollections.orders)
            .doc();
        final subtotalCents = entry.value.fold<int>(
          0,
          (total, item) =>
              total +
              ((item[FirestoreFields.subtotal] as num) * 100).round(),
        );
        final deliveryFeeCents =
            (deliveryFeePerPharmacy * 100).round();
        batch.set(orderRef, {
          FirestoreFields.customerId: customerId,
          FirestoreFields.pharmacyId: entry.key,
          FirestoreFields.items: entry.value,
          FirestoreFields.totalPrice:
              (subtotalCents + deliveryFeeCents) / 100,
          FirestoreFields.deliveryFee: deliveryFeeCents / 100,
          FirestoreFields.deliveryAddress: address,
          FirestoreFields.status: 'pending',
          FirestoreFields.needsPharmacyConfirmation: true,
          FirestoreFields.rejectionReason: null,
          FirestoreFields.paymentMethod: 'cash_on_delivery',
          FirestoreFields.paymentStatus: 'unpaid',
          FirestoreFields.paymentTransactionId: null,
          FirestoreFields.paidAt: null,
          FirestoreFields.createdAt: FieldValue.serverTimestamp(),
          FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
        });
        orderIds.add(orderRef.id);
      }
      await batch.commit();
      return orderIds;
    } on FirebaseException catch (error) {
      throw CustomerOrderServiceException(_firestoreErrorMessage(error));
    }
  }

  String _requiredString(Object? value, {required int maxLength}) {
    if (value is! String ||
        value.trim().isEmpty ||
        value.trim().length > maxLength) {
      throw const CustomerOrderServiceException(
        'بيانات أحد الأدوية غير مكتملة. راجع السلة وحاول مرة أخرى.',
      );
    }
    return value.trim();
  }

  Map<String, Object?> _cleanDeliveryAddress(
    Map<String, Object?> address,
  ) {
    final label = address[FirestoreFields.label];
    final value = address[FirestoreFields.address];
    final phone = address[FirestoreFields.phone];
    if (value is! String ||
        value.trim().isEmpty ||
        value.trim().length > 500 ||
        phone is! String ||
        phone.trim().isEmpty ||
        phone.trim().length > 30) {
      throw const CustomerOrderServiceException(
        'عنوان التوصيل أو رقم الهاتف غير صالح.',
      );
    }
    final latitude = address[FirestoreFields.latitude];
    final longitude = address[FirestoreFields.longitude];
    return {
      FirestoreFields.label: label is String && label.trim().length <= 80
          ? label.trim()
          : '',
      FirestoreFields.address: value.trim(),
      FirestoreFields.phone: phone.trim(),
      FirestoreFields.latitude:
          latitude is num &&
                  latitude.isFinite &&
                  latitude >= -90 &&
                  latitude <= 90
              ? latitude.toDouble()
              : null,
      FirestoreFields.longitude:
          longitude is num &&
                  longitude.isFinite &&
                  longitude >= -180 &&
                  longitude <= 180
              ? longitude.toDouble()
              : null,
    };
  }

  Future<void> requestManualReturn({
    required String orderId,
    required String reason,
  }) async {
    try {
      await _functions.httpsCallable('requestOrderReturn').call<void>({
        'orderId': orderId,
        'reason': reason,
      });
    } on FirebaseFunctionsException catch (error) {
      throw CustomerOrderServiceException(_functionErrorMessage(error));
    }
  }
}
