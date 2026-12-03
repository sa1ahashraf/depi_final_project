import 'dart:convert';

import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:http/http.dart' as http;

class MedicineApiException implements Exception {
  final String message;

  const MedicineApiException(this.message);

  @override
  String toString() => message;
}

/// Searches the Egyptian drug database and uses its listed EGP prices.
class MedicineApiService {
  static const String endpointUrl =
      'https://raw.githubusercontent.com/karem505/egyptian-drug-database/'
      '82809ebb972adf976d5301689cdab68b00346f71/data/egyptian-drugs.json';

  final http.Client _client;
  Future<List<Map<String, dynamic>>>? _databaseRequest;

  MedicineApiService({http.Client? client})
    : _client = client ?? http.Client();

  Future<List<PharmacyInventoryItemModel>> searchMedicinesFromApi(
    String query, {
    String pharmacyId = 'pharmacy_el_ezaby',
  }) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.length < 2) return const [];

    final database = await _loadDatabase();
    final results = <PharmacyInventoryItemModel>[];
    for (var index = 0; index < database.length && results.length < 20; index++) {
      final entry = database[index];
      final nameEn = _readText(entry, 'commercial_name_en');
      final nameAr = _readText(entry, 'commercial_name_ar');
      final scientificName = _readText(entry, 'scientific_name');
      final manufacturer = _readText(entry, 'manufacturer');
      final drugClass = _readText(entry, 'drug_class');
      final searchFields = [
        nameEn,
        nameAr,
        scientificName,
        manufacturer,
        drugClass,
      ];
      if (!searchFields.any(
        (field) => field.toLowerCase().contains(cleanQuery),
      )) {
        continue;
      }

      final name = nameEn.isNotEmpty ? nameEn : nameAr;
      if (name.isEmpty) continue;

      final rawPrice = entry['price_egp'];
      final price = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '');
      if (price == null || price <= 0) continue;

      final rawId = 'egyptian_drug_$index';
      final details = [manufacturer, drugClass]
          .where((value) => value.isNotEmpty)
          .join(' • ');
      results.add(
        PharmacyInventoryItemModel(
          id: '${pharmacyId}_$rawId',
          pharmacyId: pharmacyId,
          medicineId: rawId,
          name: name,
          genericName: scientificName.isNotEmpty ? scientificName : nameAr,
          description: details,
          category: drugClass.isNotEmpty ? drugClass : 'جميع الأدوية',
          price: price,
          priceVerified: true,
          quantity: 0,
          stockVerified: false,
          unitDescription: _routeDescription(_readText(entry, 'route')),
          form: _medicineForm(
            _readText(entry, 'route'),
            name,
          ),
          isAvailable: false,
          publicVisible: true,
          updatedAt: DateTime.now(),
        ),
      );
    }

    return results;
  }

  Future<List<PharmacyInventoryItemModel>> applyOfficialPrices(
    Iterable<PharmacyInventoryItemModel> items,
  ) async {
    final database = await _loadDatabase();
    return items.map((item) {
      final price = _findOfficialPrice(item, database);
      return item.copyWith(
        price: price ?? 0,
        priceVerified: price != null,
        updatedAt: DateTime.now(),
      );
    }).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> _loadDatabase() async {
    final request = _databaseRequest ??= _fetchDatabase();
    try {
      return await request;
    } on Exception {
      if (identical(_databaseRequest, request)) {
        _databaseRequest = null;
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _fetchDatabase() async {
    final response = await _client
        .get(Uri.parse(endpointUrl))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw MedicineApiException(
        'Medicine database request failed with status ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const FormatException('Medicine database must be a JSON array.');
    }
    return decoded
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  static String _readText(Map<String, dynamic> entry, String key) =>
      entry[key]?.toString().trim() ?? '';

  static double? _findOfficialPrice(
    PharmacyInventoryItemModel item,
    List<Map<String, dynamic>> database,
  ) {
    final itemNameTokens = _nameTokens(item.name);
    final itemNumbers = _numberTokens('${item.name} ${item.unitDescription}');
    if (itemNameTokens.isEmpty && itemNumbers.isEmpty) return null;
    final candidates = <({double price, int nameLength})>[];

    for (final entry in database) {
      final rawPrice = entry['price_egp'];
      final price = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '');
      if (price == null || price <= 0) continue;

      final names = [
        _readText(entry, 'commercial_name_en'),
        _readText(entry, 'commercial_name_ar'),
      ].where((name) => name.isNotEmpty);
      final matchingNameLengths = <int>[];
      for (final name in names) {
        final tokens = _nameTokens(name);
        final numbers = _numberTokens(name);
        if (itemNameTokens.every(tokens.contains) &&
            itemNumbers.every(numbers.contains)) {
          matchingNameLengths.add(tokens.length);
        }
      }
      if (matchingNameLengths.isNotEmpty) {
        candidates.add((
          price: price,
          nameLength: matchingNameLengths.reduce(
            (left, right) => left < right ? left : right,
          ),
        ));
      }
    }

    if (candidates.isEmpty) return null;
    final shortestName = candidates
        .map((candidate) => candidate.nameLength)
        .reduce((left, right) => left < right ? left : right);
    final bestCandidates = candidates
        .where((candidate) => candidate.nameLength == shortestName)
        .toList();
    final prices = bestCandidates.map((candidate) => candidate.price).toSet();
    return prices.length == 1 ? prices.single : null;
  }

  static Set<String> _nameTokens(String value) {
    const ignoredTokens = {
      'MG',
      'MCG',
      'G',
      'GM',
      'ML',
      'L',
      'IU',
      'TAB',
      'TABS',
      'TABLET',
      'TABLETS',
      'CAP',
      'CAPS',
      'CAPSULE',
      'CAPSULES',
      'FCT',
      'FCTABS',
      'FC',
      'COATED',
      'ORAL',
      'DIS',
      'DISPERSIBLE',
    };
    return value
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9\u0600-\u06FF]+'), ' ')
        .split(' ')
        .where((token) => token.isNotEmpty && !ignoredTokens.contains(token))
        .map((token) {
          if (token == 'TABLET' || token == 'TABLETS' || token == 'TABS') {
            return 'TAB';
          }
          if (token == 'CAPSULE' || token == 'CAPSULES' || token == 'CAPS') {
            return 'CAP';
          }
          return token;
        })
        .where((token) => !RegExp(r'^\d+(?:\.\d+)?$').hasMatch(token))
        .toSet();
  }

  static Set<String> _numberTokens(String value) => RegExp(
    r'\d+(?:\.\d+)?',
  ).allMatches(value).map((match) => match.group(0)!).toSet();

  static MedicineForm _medicineForm(String route, String name) {
    final normalizedRoute = route.toUpperCase();
    final normalizedName = name.toUpperCase();
    if (normalizedRoute.contains('LIQUID') ||
        normalizedName.contains('SYRUP') ||
        normalizedName.contains('SUSP.')) {
      return MedicineForm.syrup;
    }
    if (normalizedRoute.contains('INJECTION')) return MedicineForm.injection;
    if (normalizedRoute.contains('TOPICAL')) return MedicineForm.cream;
    if (normalizedRoute.contains('SPRAY')) return MedicineForm.spray;
    if (normalizedName.contains('CAPS')) return MedicineForm.capsule;
    if (normalizedRoute.contains('SOLID')) return MedicineForm.tablet;
    return MedicineForm.other;
  }

  static String _routeDescription(String route) {
    switch (route.toUpperCase()) {
      case 'ORAL.SOLID':
        return 'أقراص أو كبسولات';
      case 'ORAL.LIQUID':
        return 'شراب';
      case 'INJECTION':
        return 'حقن';
      case 'TOPICAL':
        return 'استعمال موضعي';
      case 'RECTAL':
        return 'استعمال شرجي';
      case 'SPRAY':
        return 'بخاخ';
      default:
        return route.isEmpty ? 'عبوة' : route;
    }
  }
}
