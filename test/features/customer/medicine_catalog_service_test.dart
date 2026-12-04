import 'dart:convert';

import 'package:depi_final_project/features/customer/shared/services/medicine_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const firebaseUrl = 'https://example.firebaseio.test/medicines.json';
  final apiDatabase = [
    {
      'commercial_name_en': 'PANADOL EXTRA 24 F.C.TABS.',
      'commercial_name_ar': 'بانادول إكسترا',
      'scientific_name': 'PARACETAMOL + CAFFEINE',
      'drug_class': 'ANALGESIC',
      'route': 'ORAL.SOLID',
      'price_egp': 67.5,
    },
    {
      'commercial_name_en': 'API ONLY MEDICINE 20 MG',
      'scientific_name': 'EXAMPLE ACTIVE',
      'drug_class': 'GENERAL',
      'route': 'ORAL.SOLID',
      'price_egp': 15,
    },
    {
      'commercial_name_en': 'FUCIDIN 2% CREAM 15 G',
      'scientific_name': 'FUSIDIC ACID',
      'drug_class': 'TOPICAL ANTIBIOTIC',
      'route': 'TOPICAL',
      'price_egp': 50,
    },
  ];

  test('normalizes Firebase arrays and keyed objects', () {
    final array = MedicineApiService.normalizeFirebasePayload([
      {'name': 'Medicine A'},
    ]);
    final keyed = MedicineApiService.normalizeFirebasePayload({
      'firebase-key': {'name': 'Medicine B'},
    });

    expect(array.single['name'], 'Medicine A');
    expect(keyed.single['id'], 'firebase-key');
    expect(keyed.single['name'], 'Medicine B');
  });

  test(
    'merges Firebase inventory and API catalog without duplicate products',
    () async {
      final firebaseData = {
        'panadol-key': {
          'name': 'Panadol Extra',
          'generic_name': 'Paracetamol + Caffeine',
          'category': 'مسكنات وحرارة',
          'form': 'tablet',
          'unit_description': '24 tablets',
          'pharmacy_id': 'pharmacy_alpha',
          'stock_quantity': 3,
          'reserved_quantity': 1,
          'is_available': true,
          'price': 1,
        },
        'firebase-only-key': {
          'name': 'Firebase Only Medicine',
          'generic_name': 'Example Active',
          'category': 'أدوية عامة',
          'form': 'capsule',
          'unit_description': '10 capsules',
          'pharmacy_id': 'pharmacy_alpha',
          'available_boxes': '5',
        },
        'fucidin-key': {
          'name': 'Fucidin 2% Cream',
          'generic_name': 'Fusidic acid',
          'category': 'عناية جلدية',
          'form': 'ointment',
          'unit_description': '15 جم',
          'pharmacy_id': 'pharmacy_alpha',
          'stock_quantity': 2,
        },
      };
      final client = MockClient((request) async {
        if (request.url.toString() == MedicineApiService.endpointUrl) {
          return http.Response.bytes(utf8.encode(jsonEncode(apiDatabase)), 200);
        }
        if (request.url.toString() == firebaseUrl) {
          return http.Response.bytes(
            utf8.encode(jsonEncode(firebaseData)),
            200,
          );
        }
        return http.Response('', 404);
      });
      final service = MedicineApiService(
        client: client,
        firebaseJsonUrl: firebaseUrl,
      );

      final catalog = await service.loadUnifiedCatalog(
        pharmacyId: 'pharmacy_alpha',
      );
      final panadol = catalog.where((item) => item.name == 'Panadol Extra');
      final firebaseOnly = catalog.singleWhere(
        (item) => item.name == 'Firebase Only Medicine',
      );
      final apiOnly = catalog.singleWhere(
        (item) => item.name == 'API ONLY MEDICINE 20 MG',
      );
      final supplement = catalog.singleWhere(
        (item) => item.name == 'Amoxil 500 mg',
      );
      final fucidin = catalog.where((item) => item.name == 'Fucidin 2% Cream');

      expect(panadol, hasLength(1));
      expect(panadol.single.price, 67.5);
      expect(panadol.single.priceVerified, isTrue);
      expect(panadol.single.availableQuantity, 2);
      expect(firebaseOnly.form.value, 'capsule');
      expect(firebaseOnly.stockVerified, isTrue);
      expect(fucidin, hasLength(1));
      expect(fucidin.single.form.value, 'ointment');
      expect(fucidin.single.price, 50);
      expect(apiOnly.price, 15);
      expect(apiOnly.stockVerified, isFalse);
      expect(supplement.priceVerified, isFalse);
      expect(supplement.canPurchase, isFalse);
    },
  );

  test(
    'uses API and supplemental catalog when Firebase request fails',
    () async {
      final client = MockClient((request) async {
        if (request.url.toString() == MedicineApiService.endpointUrl) {
          return http.Response.bytes(utf8.encode(jsonEncode(apiDatabase)), 200);
        }
        return http.Response('unavailable', 503);
      });
      final service = MedicineApiService(
        client: client,
        firebaseJsonUrl: firebaseUrl,
      );

      final catalog = await service.loadUnifiedCatalog();

      expect(
        catalog.any((item) => item.name == 'API ONLY MEDICINE 20 MG'),
        isTrue,
      );
      expect(catalog.any((item) => item.name == 'Amoxil 500 mg'), isTrue);
    },
  );

  test(
    'matches prices in a large catalog without quadratic scanning',
    () async {
      const medicineCount = 3000;
      final largeDatabase = List.generate(
        medicineCount,
        (index) => {
          'commercial_name_en':
              'BRAND${index.toString().padLeft(5, '0')} MEDICINE 20 MG',
          'drug_class': 'GENERAL',
          'route': 'ORAL.SOLID',
          'price_egp': index + 1,
        },
      );
      final client = MockClient((request) async {
        if (request.url.toString() == MedicineApiService.endpointUrl) {
          return http.Response.bytes(
            utf8.encode(jsonEncode(largeDatabase)),
            200,
          );
        }
        return http.Response('', 404);
      });
      final service = MedicineApiService(client: client);
      final stopwatch = Stopwatch()..start();

      final catalog = await service.loadUnifiedCatalog();

      stopwatch.stop();
      expect(catalog, hasLength(medicineCount + 12));
      expect(catalog.first.price, 1);
      expect(catalog[medicineCount - 1].price, medicineCount);
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 10)));
    },
  );

  test('rejects malformed catalog JSON after chunk boundaries', () async {
    final malformedCatalog = jsonEncode(
      List.generate(130, (index) => {'commercial_name_en': 'MEDICINE $index'}),
    ).replaceFirst(']', ',]');
    final client = MockClient((request) async {
      if (request.url.toString() == MedicineApiService.endpointUrl) {
        return http.Response(malformedCatalog, 200);
      }
      return http.Response('', 404);
    });
    final service = MedicineApiService(client: client);

    await expectLater(service.loadUnifiedCatalog(), throwsFormatException);
  });
}
