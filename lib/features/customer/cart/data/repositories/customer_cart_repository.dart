import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/cart_item_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_detail_model.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';

class PersistedCartData {
  final Map<String, CartItemModel> items;
  final Set<String> selectedPharmacyIds;

  const PersistedCartData({
    this.items = const {},
    this.selectedPharmacyIds = const {},
  });
}

class CustomerCartRepository {
  final FirebaseFirestore? _firestoreOverride;
  final bool enableFirestoreSync;

  CustomerCartRepository({
    FirebaseFirestore? firestore,
    this.enableFirestoreSync = true,
  }) : _firestoreOverride = firestore;

  FirebaseFirestore? _tryGetFirestore() {
    if (!enableFirestoreSync) return null;
    if (_firestoreOverride != null) return _firestoreOverride;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  Future<PersistedCartData> loadCart(String userId) async {
    if (userId.isEmpty) return const PersistedCartData();
    final firestore = _tryGetFirestore();
    if (firestore == null) return const PersistedCartData();

    try {
      final doc = await firestore
          .collection('carts')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 4));
      final data = doc.data();
      if (data == null) return const PersistedCartData();

      final rawItems = (data['items'] as List<dynamic>?) ?? const [];
      final items = <String, CartItemModel>{};
      for (final entry in rawItems) {
        if (entry is! Map) continue;
        final map = Map<String, dynamic>.from(entry);
        final key = map['key'] as String? ?? '';
        final itemMap = map['item'] is Map
            ? Map<String, dynamic>.from(map['item'] as Map)
            : <String, dynamic>{};
        final itemId = itemMap['id'] as String? ?? '';
        final pharmacyId = map['pharmacyId'] as String? ?? '';
        if (key.isEmpty || itemId.isEmpty || pharmacyId.isEmpty) continue;

        final inventoryItem = PharmacyInventoryItemModel(
          id: itemId,
          pharmacyId: pharmacyId,
          medicineId: itemMap['medicineId'] as String? ?? itemId,
          name: itemMap['name'] as String? ?? '',
          genericName: itemMap['genericName'] as String? ?? '',
          description: itemMap['description'] as String? ?? '',
          category: itemMap['category'] as String? ?? 'جميع الأدوية',
          price: (itemMap['price'] as num?)?.toDouble() ?? 0.0,
          quantity: (itemMap['stockQuantity'] as num?)?.toInt() ?? 10,
          unitDescription: itemMap['unitDescription'] as String? ?? '',
          form: MedicineForm.values.firstWhere(
            (f) => f.value == itemMap['form'],
            orElse: () => MedicineForm.tablet,
          ),
          isAvailable: itemMap['isAvailable'] as bool? ?? true,
          publicVisible: true,
          updatedAt: DateTime.now(),
        );

        final pharmacyName = map['pharmacyName'] as String? ?? 'صيدلية';
        final pharmacyAddress = map['pharmacyAddress'] as String?;
        final pharmacyDeliveryTime = map['pharmacyDeliveryTime'] as String?;
        final pharmacy = PharmacyDetailModel(
          id: pharmacyId,
          name: pharmacyName,
          address: pharmacyAddress ?? '',
          deliveryTime: pharmacyDeliveryTime ?? '20-30 دقيقة',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        items[key] = CartItemModel(
          item: inventoryItem,
          quantity: (map['quantity'] as num?)?.toInt() ?? 1,
          pharmacyId: pharmacyId,
          pharmacyName: pharmacyName,
          pharmacyAddress: pharmacyAddress,
          pharmacyDeliveryTime: pharmacyDeliveryTime,
          pharmacy: pharmacy,
        );
      }

      final selected =
          (data['selectedPharmacyIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((id) => items.values.any((i) => i.effectivePharmacyId == id))
              .toSet() ??
          items.values.map((e) => e.effectivePharmacyId).toSet();

      return PersistedCartData(
        items: items,
        selectedPharmacyIds: selected,
      );
    } catch (_) {
      return const PersistedCartData();
    }
  }

  Future<void> saveCart({
    required String userId,
    required Map<String, CartItemModel> items,
    required Set<String> selectedPharmacyIds,
  }) async {
    if (userId.isEmpty) return;
    final firestore = _tryGetFirestore();
    if (firestore == null) return;

    try {
      await firestore
          .collection('carts')
          .doc(userId)
          .set({
            'userId': userId,
            'selectedPharmacyIds': selectedPharmacyIds.toList(),
            'items': items.entries.map((e) {
              final cartItem = e.value;
              return {
                'key': e.key,
                'quantity': cartItem.quantity,
                'pharmacyId': cartItem.effectivePharmacyId,
                'pharmacyName': cartItem.effectivePharmacyName,
                'pharmacyAddress': cartItem.pharmacyAddress,
                'pharmacyDeliveryTime': cartItem.pharmacyDeliveryTime,
                'item': {
                  'id': cartItem.item.id,
                  'medicineId': cartItem.item.medicineId,
                  'name': cartItem.item.name,
                  'genericName': cartItem.item.genericName,
                  'description': cartItem.item.description,
                  'category': cartItem.item.category,
                  'price': cartItem.item.price,
                  'stockQuantity': cartItem.item.quantity,
                  'unitDescription': cartItem.item.unitDescription,
                  'form': cartItem.item.form.value,
                  'isAvailable': cartItem.item.isAvailable,
                },
              };
            }).toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // Non-fatal offline fallback
    }
  }
}
