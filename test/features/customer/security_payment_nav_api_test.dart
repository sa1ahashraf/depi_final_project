import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/core/models/address_model.dart';
import 'package:depi_final_project/features/customer/orders/data/repositories/firebase_customer_order_repository.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';

void main() {
  final now = DateTime(2026, 12, 1, 12, 0);

  final medicine = PharmacyInventoryItemModel(
    id: 'pharmacy_el_ezaby_inv_1',
    pharmacyId: 'pharmacy_el_ezaby',
    medicineId: 'med_1',
    name: 'Panadol Extra',
    genericName: 'باراسيتامول',
    description: 'مسكن للصداع',
    category: 'مسكنات وحرارة',
    price: 45.0,
    quantity: 10,
    unitDescription: '24 قرص',
    form: MedicineForm.tablet,
    isAvailable: true,
    publicVisible: true,
    updatedAt: now,
  );

  test('Per-user isolation: switching users clears previous local orders and addresses', () async {
    final repo = FirebaseCustomerOrderRepository(
      enableFirestoreSync: false,
      seedDemoData: false,
    );
    repo.setAuthenticatedCustomerId('user_a');
    await repo.saveAddress(
      AddressModel(
        id: '',
        userId: 'user_a',
        label: 'المنزل',
        address: 'شارع 9، المعادي',
        phone: '01012345678',
        latitude: 29.96,
        longitude: 31.25,
        isDefault: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    expect((await repo.getSavedAddresses('user_a')).length, 1);

    // Switch to user_b -> user_a data must not leak
    repo.setAuthenticatedCustomerId('user_b');
    expect((await repo.getSavedAddresses('user_b')).isEmpty, true);
    repo.dispose();
  });

  test('AddressModel restores legacy saved address fields', () {
    final address = AddressModel.fromMap({
      'uid': 'user_a',
      'title': 'المنزل',
      'addressLine': 'شارع 9، المعادي',
      'phoneNumber': '01012345678',
    }, documentId: 'legacy-address');

    expect(address.id, 'legacy-address');
    expect(address.userId, 'user_a');
    expect(address.label, 'المنزل');
    expect(address.address, 'شارع 9، المعادي');
    expect(address.phone, '01012345678');
  });

  test(
    'MedicineApiService uses catalog prices without inventing pharmacy stock',
    () async {
      var requestCount = 0;
      final mockClient = MockClient((request) async {
        requestCount++;
        expect(request.url.host, 'raw.githubusercontent.com');
        expect(
          request.url.path,
          '/karem505/egyptian-drug-database/82809ebb972adf976d5301689cdab68b00346f71/data/egyptian-drugs.json',
        );
        expect(request.url.queryParameters, isEmpty);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {
                'commercial_name_en': 'PANADOL EXTRA 24 F.C.TABS.',
                'commercial_name_ar': 'بانادول إكسترا',
                'scientific_name': 'PARACETAMOL + CAFFEINE',
                'manufacturer': 'GSK',
                'drug_class': 'ANALGESIC',
                'route': 'ORAL.SOLID',
                'price_egp': 64.5,
              },
              {
                'commercial_name_en': 'PANADOL EXTRA INVALID PRICE',
                'scientific_name': 'PARACETAMOL',
                'route': 'ORAL.SOLID',
              },
            ]),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final apiService = MedicineApiService(client: mockClient);
      final results = await apiService.searchMedicinesFromApi('panadol');
      final apiPanadol = results.singleWhere(
        (item) => item.name == 'PANADOL EXTRA 24 F.C.TABS.',
      );
      expect(apiPanadol.genericName, 'PARACETAMOL + CAFFEINE');
      expect(apiPanadol.price, 64.5);
      expect(apiPanadol.priceVerified, true);
      expect(apiPanadol.stockVerified, false);
      expect(apiPanadol.availableQuantity, 0);
      expect(apiPanadol.canPurchase, false);
      expect(apiPanadol.unitDescription, 'أقراص أو كبسولات');

      final refreshed = await apiService.applyOfficialPrices([medicine]);
      expect(refreshed.single.price, 64.5);
      expect(refreshed.single.priceVerified, true);

      final unmatched = medicine.copyWith(name: 'Unknown Medicine');
      final withoutOfficialPrice = await apiService.applyOfficialPrices([
        unmatched,
      ]);
      expect(withoutOfficialPrice.single.price, 0);
      expect(withoutOfficialPrice.single.priceVerified, false);

      await apiService.searchMedicinesFromApi('caffeine');
      expect(requestCount, 1);
    },
  );
}
