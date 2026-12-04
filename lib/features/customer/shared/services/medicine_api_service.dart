import 'dart:convert';

import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:flutter/foundation.dart';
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
  static const String firebaseJsonUrlFromEnvironment = String.fromEnvironment(
    'FIREBASE_DRUGS_JSON_URL',
  );
  static final http.Client _sharedClient = http.Client();
  static Future<List<Map<String, dynamic>>>? _sharedDatabaseRequest;
  static Future<List<Map<String, dynamic>>>? _sharedFirebaseDatabaseRequest;
  static Future<_OfficialPriceIndex>? _sharedOfficialPriceIndexRequest;
  static _OfficialPriceIndex? _sharedOfficialPriceIndex;

  final http.Client _client;
  final bool _usesSharedDatabase;
  final String? _firebaseJsonUrlOverride;
  Future<List<Map<String, dynamic>>>? _databaseRequest;
  Future<List<Map<String, dynamic>>>? _firebaseDatabaseRequest;
  _OfficialPriceIndex? _officialPriceIndex;
  Future<_OfficialPriceIndex>? _officialPriceIndexRequest;

  MedicineApiService({http.Client? client, String? firebaseJsonUrl})
    : _client = client ?? _sharedClient,
      _usesSharedDatabase = client == null,
      _firebaseJsonUrlOverride = firebaseJsonUrl;

  Future<List<PharmacyInventoryItemModel>> searchMedicinesFromApi(
    String query, {
    String pharmacyId = 'pharmacy_el_ezaby',
  }) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.length < 2) return const [];

    final catalog = await loadUnifiedCatalog(pharmacyId: pharmacyId);
    return catalog
        .where(
          (item) => [
            item.name,
            item.genericName,
            item.description,
            item.category,
          ].any((field) => field.toLowerCase().contains(cleanQuery)),
        )
        .take(20)
        .toList(growable: false);
  }

  Future<List<PharmacyInventoryItemModel>> loadUnifiedCatalog({
    String? pharmacyId,
    Iterable<PharmacyInventoryItemModel> firestoreInventory = const [],
  }) async {
    final databaseRequest = _loadDatabase();
    final firebaseRequest = _loadFirebaseDatabase();
    final database = await databaseRequest;
    final firebaseRecords = await firebaseRequest;
    final priceIndex = await _getOfficialPriceIndex(database);
    final firebaseItems = <PharmacyInventoryItemModel>[];
    for (var index = 0; index < firebaseRecords.length; index++) {
      await _yieldToWeb(index);
      final item = _firebaseItem(firebaseRecords[index], index);
      if (item != null &&
          (pharmacyId == null ||
              item.pharmacyId.isEmpty ||
              item.pharmacyId == pharmacyId)) {
        firebaseItems.add(item);
      }
    }

    final inventoryByKey = <String, PharmacyInventoryItemModel>{};
    final inventoryCandidates = [...firestoreInventory, ...firebaseItems];
    for (var index = 0; index < inventoryCandidates.length; index++) {
      await _yieldToWeb(index);
      final item = inventoryCandidates[index];
      if (!item.stockVerified || item.pharmacyId.isEmpty) continue;
      final identity = _medicineIdentity(item);
      if (identity.isEmpty) continue;
      final key = '${item.pharmacyId}|$identity';
      inventoryByKey.putIfAbsent(key, () => item);
    }

    final inventoryItems = inventoryByKey.values.toList(growable: false);
    final stockedIdentities = inventoryItems.map(_medicineIdentity).toSet();
    final catalogByIdentity = <String, PharmacyInventoryItemModel>{};
    var index = 0;
    for (final item in firebaseItems.where((item) => !item.stockVerified)) {
      await _yieldToWeb(index);
      final identity = _medicineIdentity(item);
      if (identity.isNotEmpty && !stockedIdentities.contains(identity)) {
        catalogByIdentity.putIfAbsent(identity, () => item);
      }
      index++;
    }
    for (
      var databaseIndex = 0;
      databaseIndex < database.length;
      databaseIndex++
    ) {
      await _yieldToWeb(index);
      final item = _apiItem(database[databaseIndex], databaseIndex, pharmacyId);
      final identity = _medicineIdentity(item);
      if (identity.isNotEmpty && !stockedIdentities.contains(identity)) {
        catalogByIdentity.putIfAbsent(identity, () => item);
      }
      index++;
    }
    for (final item in _supplementalItems(pharmacyId)) {
      final identity = _medicineIdentity(item);
      if (identity.isNotEmpty && !stockedIdentities.contains(identity)) {
        catalogByIdentity.putIfAbsent(identity, () => item);
      }
    }

    final merged = [...inventoryItems, ...catalogByIdentity.values];
    final now = DateTime.now();
    final pricedItems = <PharmacyInventoryItemModel>[];
    for (var itemIndex = 0; itemIndex < merged.length; itemIndex++) {
      await _yieldToWeb(itemIndex);
      final item = merged[itemIndex];
      final price = priceIndex.find(item);
      pricedItems.add(
        item.copyWith(
          price: price ?? 0,
          priceVerified: price != null,
          updatedAt: now,
        ),
      );
    }
    return pricedItems;
  }

  Future<List<PharmacyInventoryItemModel>> applyOfficialPrices(
    Iterable<PharmacyInventoryItemModel> items,
  ) async {
    final database = await _loadDatabase();
    final priceIndex = await _getOfficialPriceIndex(database);
    final itemList = items.toList(growable: false);
    final now = DateTime.now();
    final pricedItems = <PharmacyInventoryItemModel>[];
    for (var index = 0; index < itemList.length; index++) {
      await _yieldToWeb(index);
      final item = itemList[index];
      final price = priceIndex.find(item);
      pricedItems.add(
        item.copyWith(
          price: price ?? 0,
          priceVerified: price != null,
          updatedAt: now,
        ),
      );
    }
    return pricedItems;
  }

  List<PharmacyInventoryItemModel> mergeInventoryAndCatalog({
    required Iterable<PharmacyInventoryItemModel> inventory,
    required Iterable<PharmacyInventoryItemModel> catalog,
  }) {
    final inventoryItems = inventory
        .where((item) => item.stockVerified && item.pharmacyId.isNotEmpty)
        .toList(growable: false);
    final identities = inventoryItems.map(_medicineIdentity).toSet();
    final merged = [...inventoryItems];
    for (final item in catalog) {
      if (item.stockVerified) continue;
      final identity = _medicineIdentity(item);
      if (identity.isNotEmpty && identities.add(identity)) {
        merged.add(item);
      }
    }
    return merged;
  }

  Future<List<Map<String, dynamic>>> _loadFirebaseDatabase() async {
    final configuredUrl =
        (_firebaseJsonUrlOverride ?? firebaseJsonUrlFromEnvironment).trim();
    if (configuredUrl.isEmpty) return const [];

    final request = _usesSharedDatabase
        ? (_sharedFirebaseDatabaseRequest ??= _fetchFirebaseDatabase(
            configuredUrl,
          ))
        : (_firebaseDatabaseRequest ??= _fetchFirebaseDatabase(configuredUrl));
    try {
      return await request;
    } on Exception catch (error) {
      if (_usesSharedDatabase &&
          identical(_sharedFirebaseDatabaseRequest, request)) {
        _sharedFirebaseDatabaseRequest = null;
      } else if (!_usesSharedDatabase &&
          identical(_firebaseDatabaseRequest, request)) {
        _firebaseDatabaseRequest = null;
      }
      debugPrint(
        'Firebase medicine catalog unavailable; using API catalog: $error',
      );
      return const [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchFirebaseDatabase(String url) async {
    final uri = Uri.parse(url);
    if (uri.scheme != 'https' || !uri.path.endsWith('.json')) {
      throw const FormatException(
        'Firebase medicine URL must be an HTTPS Realtime Database .json URL.',
      );
    }

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw MedicineApiException(
        'Firebase medicine request failed with status ${response.statusCode}.',
      );
    }

    return normalizeFirebasePayload(jsonDecode(response.body));
  }

  static List<Map<String, dynamic>> normalizeFirebasePayload(dynamic payload) {
    final records = <Map<String, dynamic>>[];

    void collect(dynamic value, String key) {
      if (value is List) {
        for (var index = 0; index < value.length; index++) {
          collect(value[index], '$key-$index');
        }
        return;
      }
      if (value is! Map) return;

      final record = Map<String, dynamic>.from(value);
      if (_firstText(record, const [
        'name',
        'medicineName',
        'medicine_name',
        'commercial_name_en',
        'commercial_name_ar',
        'productName',
        'title',
      ]).isNotEmpty) {
        record.putIfAbsent('id', () => key);
        records.add(record);
        return;
      }

      for (final entry in value.entries) {
        collect(entry.value, entry.key.toString());
      }
    }

    collect(payload, 'firebase-medicine');
    return records;
  }

  Future<List<Map<String, dynamic>>> _loadDatabase() async {
    final request = _usesSharedDatabase
        ? (_sharedDatabaseRequest ??= _fetchDatabase())
        : (_databaseRequest ??= _fetchDatabase());
    try {
      return await request;
    } on Exception {
      if (_usesSharedDatabase) {
        if (identical(_sharedDatabaseRequest, request)) {
          _sharedDatabaseRequest = null;
        }
      } else if (identical(_databaseRequest, request)) {
        _databaseRequest = null;
      }
      rethrow;
    }
  }

  Future<_OfficialPriceIndex> _getOfficialPriceIndex(
    List<Map<String, dynamic>> database,
  ) async {
    final cached = _usesSharedDatabase
        ? _sharedOfficialPriceIndex
        : _officialPriceIndex;
    if (cached != null) return cached;

    final request = _usesSharedDatabase
        ? (_sharedOfficialPriceIndexRequest ??=
              _OfficialPriceIndex.fromDatabase(database))
        : (_officialPriceIndexRequest ??= _OfficialPriceIndex.fromDatabase(
            database,
          ));
    try {
      final index = await request;
      if (_usesSharedDatabase) {
        _sharedOfficialPriceIndex = index;
      } else {
        _officialPriceIndex = index;
      }
      return index;
    } finally {
      if (_usesSharedDatabase &&
          identical(_sharedOfficialPriceIndexRequest, request)) {
        _sharedOfficialPriceIndexRequest = null;
      } else if (!_usesSharedDatabase &&
          identical(_officialPriceIndexRequest, request)) {
        _officialPriceIndexRequest = null;
      }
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

    return _decodeDatabaseInChunks(response.body);
  }

  static Future<List<Map<String, dynamic>>> _decodeDatabaseInChunks(
    String source,
  ) async {
    final arrayStart = source.indexOf('[');
    if (arrayStart < 0 || source.substring(0, arrayStart).trim().isNotEmpty) {
      throw const FormatException('Medicine database must be a JSON array.');
    }

    final records = <Map<String, dynamic>>[];
    var chunkStart = arrayStart + 1;
    var chunkItems = 0;
    var hasValueInChunk = false;
    var nestingDepth = 0;
    var inString = false;
    var escaped = false;
    var arrayEnded = false;

    Future<void> appendChunk(int end) async {
      if (end <= chunkStart) return;
      final decoded = jsonDecode('[${source.substring(chunkStart, end)}]');
      if (decoded is! List) {
        throw const FormatException('Medicine database must be a JSON array.');
      }
      for (final entry in decoded) {
        if (entry is Map) {
          records.add(Map<String, dynamic>.from(entry));
        }
      }
      chunkItems = 0;
      await _yieldToWeb(records.length);
    }

    for (var index = arrayStart + 1; index < source.length; index++) {
      final codeUnit = source.codeUnitAt(index);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (codeUnit == 0x5C) {
          escaped = true;
        } else if (codeUnit == 0x22) {
          inString = false;
        }
        continue;
      }

      if (codeUnit == 0x22) {
        if (nestingDepth == 0) hasValueInChunk = true;
        inString = true;
      } else if (codeUnit == 0x7B || codeUnit == 0x5B) {
        if (nestingDepth == 0) hasValueInChunk = true;
        nestingDepth++;
      } else if (codeUnit == 0x7D) {
        nestingDepth--;
      } else if (codeUnit == 0x5D) {
        if (nestingDepth == 0) {
          if (chunkItems > 0 && !hasValueInChunk) {
            throw const FormatException(
              'Medicine database contains an empty array item.',
            );
          }
          await appendChunk(index);
          if (source.substring(index + 1).trim().isNotEmpty) {
            throw const FormatException(
              'Unexpected data after medicine database array.',
            );
          }
          arrayEnded = true;
          break;
        }
        nestingDepth--;
      } else if (codeUnit == 0x2C && nestingDepth == 0) {
        if (!hasValueInChunk) {
          throw const FormatException(
            'Medicine database contains an empty array item.',
          );
        }
        chunkItems++;
        hasValueInChunk = false;
        if (chunkItems >= 128) {
          await appendChunk(index);
          chunkStart = index + 1;
        }
      } else if (nestingDepth == 0 &&
          codeUnit != 0x20 &&
          codeUnit != 0x09 &&
          codeUnit != 0x0A &&
          codeUnit != 0x0D) {
        hasValueInChunk = true;
      }
    }

    if (!arrayEnded || inString || nestingDepth != 0) {
      throw const FormatException('Medicine database contains invalid JSON.');
    }
    return records;
  }

  static String _readText(Map<String, dynamic> entry, String key) =>
      entry[key]?.toString().trim() ?? '';

  static PharmacyInventoryItemModel _apiItem(
    Map<String, dynamic> entry,
    int index,
    String? pharmacyId,
  ) {
    final nameEn = _readText(entry, 'commercial_name_en');
    final nameAr = _readText(entry, 'commercial_name_ar');
    final name = nameEn.isNotEmpty ? nameEn : nameAr;
    final scientificName = _readText(entry, 'scientific_name');
    final manufacturer = _readText(entry, 'manufacturer');
    final drugClass = _readText(entry, 'drug_class');
    final route = _readText(entry, 'route');
    final unitDescription = _firstText(entry, const [
      'unitDescription',
      'package_size',
      'pack_size',
      'packaging',
    ]);
    final id = 'egyptian_drug_$index';
    return PharmacyInventoryItemModel(
      id: '${pharmacyId ?? ''}_$id',
      pharmacyId: pharmacyId ?? '',
      medicineId: id,
      name: name,
      genericName: scientificName.isNotEmpty ? scientificName : nameAr,
      description: [
        manufacturer,
        drugClass,
      ].where((value) => value.isNotEmpty).join(' • '),
      category: drugClass.isNotEmpty ? drugClass : 'جميع الأدوية',
      price: 0,
      priceVerified: false,
      quantity: 0,
      stockVerified: false,
      unitDescription: unitDescription.isNotEmpty
          ? unitDescription
          : _routeDescription(route),
      form: _parseForm(route) ?? _parseForm(name) ?? _medicineForm(route, name),
      isAvailable: false,
      publicVisible: true,
      updatedAt: DateTime.now(),
    );
  }

  static PharmacyInventoryItemModel? _firebaseItem(
    Map<String, dynamic> entry,
    int index,
  ) {
    final name = _firstText(entry, const [
      'name',
      'medicineName',
      'medicine_name',
      'commercial_name_en',
      'commercial_name_ar',
      'productName',
      'title',
    ]);
    if (name.isEmpty) return null;

    final pharmacyId = _firstText(entry, const ['pharmacyId', 'pharmacy_id']);
    final quantity = _firstInt(entry, const [
      'quantity',
      'stock_quantity',
      'stockQuantity',
      'available_boxes',
      'availableBoxes',
    ]);
    final reservedQuantity =
        _firstInt(entry, const ['reservedQuantity', 'reserved_quantity']) ?? 0;
    final stockVerified =
        quantity != null &&
        quantity >= 0 &&
        reservedQuantity >= 0 &&
        pharmacyId.isNotEmpty;
    final formValue = _firstText(entry, const ['form', 'dosage_form']);
    final route = _firstText(entry, const ['route', 'dosageForm']);
    final form = _parseForm(formValue) ?? _medicineForm(route, name);
    final rawId = _firstText(entry, const ['id', 'medicineId', 'medicine_id']);
    final id = rawId.isEmpty ? 'firebase_medicine_$index' : rawId;

    return PharmacyInventoryItemModel(
      id: id,
      pharmacyId: pharmacyId,
      medicineId: _firstText(entry, const ['medicineId', 'medicine_id']).isEmpty
          ? id
          : _firstText(entry, const ['medicineId', 'medicine_id']),
      name: name,
      genericName: _firstText(entry, const [
        'genericName',
        'generic_name',
        'scientific_name',
        'activeIngredient',
        'active_ingredient',
      ]),
      description: _firstText(entry, const ['description', 'details']),
      category:
          _firstText(entry, const [
            'category',
            'drugClass',
            'drug_class',
            'therapeutic_class',
          ]).isEmpty
          ? 'جميع الأدوية'
          : _firstText(entry, const [
              'category',
              'drugClass',
              'drug_class',
              'therapeutic_class',
            ]),
      price: _firstDouble(entry, const ['price', 'price_egp', 'priceEgp']) ?? 0,
      priceVerified: false,
      quantity: quantity ?? 0,
      reservedQuantity: reservedQuantity,
      stockVerified: stockVerified,
      unitDescription:
          _firstText(entry, const [
            'unitDescription',
            'unit_description',
            'packageSize',
            'package_size',
            'strength',
            'pack_size',
          ]).isEmpty
          ? _routeDescription(route)
          : _firstText(entry, const [
              'unitDescription',
              'unit_description',
              'packageSize',
              'package_size',
              'strength',
              'pack_size',
            ]),
      form: form,
      iconType: _iconType(form),
      isAvailable:
          stockVerified &&
          quantity > reservedQuantity &&
          (_firstBool(entry, const ['isAvailable', 'is_available']) ?? true),
      publicVisible:
          _firstBool(entry, const ['publicVisible', 'public_visible']) ?? true,
      updatedAt:
          DateTime.tryParse(
            _firstText(entry, const ['updatedAt', 'updated_at']),
          ) ??
          DateTime.now(),
    );
  }

  List<PharmacyInventoryItemModel> _supplementalItems(String? pharmacyId) {
    return _supplementalMedicines
        .map((entry) {
          final form = MedicineForm.values.firstWhere(
            (value) => value.value == entry['form'],
          );
          final name = entry['name']!;
          final id = 'supplemental_${_normalizeIdentity(name)}';
          return PharmacyInventoryItemModel(
            id: '${pharmacyId ?? ''}_$id',
            pharmacyId: pharmacyId ?? '',
            medicineId: id,
            name: name,
            genericName: entry['genericName']!,
            description: entry['description']!,
            category: entry['category']!,
            price: 0,
            priceVerified: false,
            quantity: 0,
            stockVerified: false,
            unitDescription: entry['unitDescription']!,
            form: form,
            iconType: _iconType(form),
            isAvailable: false,
            publicVisible: true,
            updatedAt: DateTime.now(),
          );
        })
        .toList(growable: false);
  }

  static const List<Map<String, String>> _supplementalMedicines = [
    {
      'name': 'Amoxil 500 mg',
      'genericName': 'Amoxicillin',
      'category': 'مضادات حيوية',
      'description': 'Amoxicillin antibiotic capsules',
      'form': 'capsule',
      'unitDescription': '12 كبسولة',
    },
    {
      'name': 'Augmentin 1 g',
      'genericName': 'Amoxicillin + Clavulanic acid',
      'category': 'مضادات حيوية',
      'description': 'Amoxicillin and clavulanic acid tablets',
      'form': 'tablet',
      'unitDescription': '14 قرص',
    },
    {
      'name': 'Zithromax 500 mg',
      'genericName': 'Azithromycin',
      'category': 'مضادات حيوية',
      'description': 'Azithromycin tablets',
      'form': 'tablet',
      'unitDescription': '3 أقراص',
    },
    {
      'name': 'Euthyrox 100 mcg',
      'genericName': 'Levothyroxine',
      'category': 'أدوية الغدد',
      'description': 'Levothyroxine tablets',
      'form': 'tablet',
      'unitDescription': '100 قرص',
    },
    {
      'name': 'Concor 5 mg',
      'genericName': 'Bisoprolol',
      'category': 'أدوية القلب',
      'description': 'Bisoprolol tablets',
      'form': 'tablet',
      'unitDescription': '30 قرص',
    },
    {
      'name': 'Lipitor 20 mg',
      'genericName': 'Atorvastatin',
      'category': 'أدوية القلب',
      'description': 'Atorvastatin tablets',
      'form': 'tablet',
      'unitDescription': '30 قرص',
    },
    {
      'name': 'Nexium 40 mg',
      'genericName': 'Esomeprazole',
      'category': 'أدوية الجهاز الهضمي',
      'description': 'Esomeprazole tablets',
      'form': 'tablet',
      'unitDescription': '14 قرص',
    },
    {
      'name': 'Cataflam 50 mg',
      'genericName': 'Diclofenac potassium',
      'category': 'مسكنات وحرارة',
      'description': 'Diclofenac potassium tablets',
      'form': 'tablet',
      'unitDescription': '20 قرص',
    },
    {
      'name': 'Voltaren Emulgel',
      'genericName': 'Diclofenac diethylamine',
      'category': 'مسكنات وحرارة',
      'description': 'Diclofenac topical gel',
      'form': 'gel',
      'unitDescription': 'أنبوبة جل',
    },
    {
      'name': 'Panadol Advance',
      'genericName': 'Paracetamol',
      'category': 'مسكنات وحرارة',
      'description': 'Paracetamol tablets',
      'form': 'tablet',
      'unitDescription': '24 قرص',
    },
    {
      'name': 'Otrivin Adult 0.1%',
      'genericName': 'Xylometazoline',
      'category': 'البرد والإنفلونزا',
      'description': 'Xylometazoline nasal spray',
      'form': 'spray',
      'unitDescription': 'بخاخ أنفي',
    },
    {
      'name': 'Strepsils Honey & Lemon',
      'genericName': 'Amylmetacresol + Dichlorobenzyl alcohol',
      'category': 'البرد والإنفلونزا',
      'description': 'Throat lozenges',
      'form': 'other',
      'unitDescription': '24 قرص استحلاب',
    },
  ];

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

  static Set<String> _numberTokens(String value) =>
      RegExp(r'\d+(?:\.\d+)?')
          .allMatches(value)
          .map((match) => match.group(0)!)
          .toSet();

  static String _medicineIdentity(PharmacyInventoryItemModel item) {
    final nameTokens = _nameTokens(_normalizeIdentity(item.name)).toList()
      ..sort();
    if (nameTokens.isEmpty) return '';
    final numbers = _numberTokens(
      '${item.name} ${item.unitDescription}',
    ).toList()..sort();
    final form = _parseForm('${item.name} ${item.unitDescription}')?.value;
    return '${nameTokens.join(' ')}|${numbers.join(',')}|${form ?? ''}';
  }

  static String _normalizeIdentity(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp(r'\bf[.\s]*c[.\s]*tabs?\b'), ' ')
      .replaceAll(
        RegExp(
          r'(?:أقراص|اقراص|قرص|كبسولات|كبسولة|حبوب|شراب|أمبولات|أمبول|بخاخ|قطرات|قطرة)',
        ),
        ' ',
      )
      .replaceAll(
        RegExp(r'\b(?:fctabs?|fc|tablets?|tabs?|capsules?|caps?)\b'),
        ' ',
      )
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  static String _firstText(Map<String, dynamic> entry, List<String> keys) {
    for (final key in keys) {
      final value = entry[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return '';
  }

  static int? _firstInt(Map<String, dynamic> entry, List<String> keys) {
    for (final key in keys) {
      final value = entry[key];
      if (value is int) return value;
      if (value is num && value.isFinite && value == value.roundToDouble()) {
        return value.toInt();
      }
      final parsed = int.tryParse(value?.toString().trim() ?? '');
      if (parsed != null) return parsed;
    }
    return null;
  }

  static double? _firstDouble(Map<String, dynamic> entry, List<String> keys) {
    for (final key in keys) {
      final value = entry[key];
      if (value is num && value.isFinite) return value.toDouble();
      final parsed = double.tryParse(value?.toString().trim() ?? '');
      if (parsed != null && parsed.isFinite) return parsed;
    }
    return null;
  }

  static bool? _firstBool(Map<String, dynamic> entry, List<String> keys) {
    for (final key in keys) {
      final value = entry[key];
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) {
        switch (value.trim().toLowerCase()) {
          case 'true':
          case '1':
          case 'yes':
            return true;
          case 'false':
          case '0':
          case 'no':
            return false;
        }
      }
    }
    return null;
  }

  static MedicineForm? _parseForm(String value) {
    final normalized = value.trim().toLowerCase();
    for (final form in MedicineForm.values) {
      if (form.value == normalized) return form;
    }
    if (normalized.contains('capsule') || normalized.contains('كبسول')) {
      return MedicineForm.capsule;
    }
    if (normalized.contains('syrup') || normalized.contains('شراب')) {
      return MedicineForm.syrup;
    }
    if (normalized.contains('injection') || normalized.contains('حقن')) {
      return MedicineForm.injection;
    }
    if (normalized.contains('cream') || normalized.contains('كريم')) {
      return MedicineForm.cream;
    }
    if (normalized.contains('ointment') || normalized.contains('مرهم')) {
      return MedicineForm.ointment;
    }
    if (normalized.contains('drop') || normalized.contains('قطر')) {
      return MedicineForm.drops;
    }
    if (normalized.contains('spray') || normalized.contains('بخاخ')) {
      return MedicineForm.spray;
    }
    if (normalized.contains('gel') || normalized.contains('جل')) {
      return MedicineForm.gel;
    }
    if (normalized.contains('powder') || normalized.contains('بودر')) {
      return MedicineForm.powder;
    }
    if (normalized.contains('tablet') ||
        normalized.contains('قرص') ||
        normalized.contains('أقراص')) {
      return MedicineForm.tablet;
    }
    return null;
  }

  static MedicineIconType _iconType(MedicineForm form) {
    if (form == MedicineForm.capsule) return MedicineIconType.capsule;
    if (form == MedicineForm.syrup) return MedicineIconType.syrup;
    return MedicineIconType.tablets;
  }

  static MedicineForm _medicineForm(String route, String name) {
    final normalizedRoute = route.toUpperCase();
    final normalizedName = name.toUpperCase();
    final parsedNameForm = _parseForm(name);
    if (parsedNameForm != null) return parsedNameForm;
    if (normalizedRoute.contains('LIQUID') ||
        normalizedName.contains('SYRUP') ||
        normalizedName.contains('SUSP.')) {
      return MedicineForm.syrup;
    }
    if (normalizedRoute.contains('INJECTION')) return MedicineForm.injection;
    if (normalizedRoute.contains('TOPICAL')) {
      return _parseForm(name) ?? MedicineForm.cream;
    }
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

class _OfficialPriceIndex {
  final Map<String, List<_OfficialPriceCandidate>> _byNameToken;
  final Map<String, List<_OfficialPriceCandidate>> _byNumberToken;

  const _OfficialPriceIndex(this._byNameToken, this._byNumberToken);

  static Future<_OfficialPriceIndex> fromDatabase(
    List<Map<String, dynamic>> database,
  ) async {
    final byNameToken = <String, List<_OfficialPriceCandidate>>{};
    final byNumberToken = <String, List<_OfficialPriceCandidate>>{};

    for (var index = 0; index < database.length; index++) {
      await _yieldToWeb(index);
      final entry = database[index];
      final rawPrice = entry['price_egp'];
      final price = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '');

      if (price != null && price > 0) {
        for (final name in [
          MedicineApiService._readText(entry, 'commercial_name_en'),
          MedicineApiService._readText(entry, 'commercial_name_ar'),
        ]) {
          if (name.isEmpty) continue;
          final nameTokens = MedicineApiService._nameTokens(name);
          final numberTokens = MedicineApiService._numberTokens(name);
          if (nameTokens.isEmpty && numberTokens.isEmpty) continue;

          final candidate = _OfficialPriceCandidate(
            price: price,
            nameTokens: nameTokens,
            numberTokens: numberTokens,
            nameLength: nameTokens.length,
          );
          for (final token in nameTokens) {
            byNameToken.putIfAbsent(token, () => []).add(candidate);
          }
          for (final token in numberTokens) {
            byNumberToken.putIfAbsent(token, () => []).add(candidate);
          }
        }
      }
      await _yieldToWeb(index);
    }

    return _OfficialPriceIndex(byNameToken, byNumberToken);
  }

  double? find(PharmacyInventoryItemModel item) {
    final itemNameTokens = MedicineApiService._nameTokens(item.name);
    final itemNumbers = MedicineApiService._numberTokens(
      '${item.name} ${item.unitDescription}',
    );
    if (itemNameTokens.isEmpty && itemNumbers.isEmpty) return null;

    final candidateLists = <List<_OfficialPriceCandidate>>[];
    for (final token in itemNameTokens) {
      final candidates = _byNameToken[token];
      if (candidates == null) return null;
      candidateLists.add(candidates);
    }
    for (final token in itemNumbers) {
      final candidates = _byNumberToken[token];
      if (candidates == null) return null;
      candidateLists.add(candidates);
    }
    candidateLists.sort((left, right) => left.length.compareTo(right.length));

    int? shortestNameLength;
    final prices = <double>{};
    for (final candidate in candidateLists.first) {
      if (!itemNameTokens.every(candidate.nameTokens.contains) ||
          !itemNumbers.every(candidate.numberTokens.contains)) {
        continue;
      }

      if (shortestNameLength == null ||
          candidate.nameLength < shortestNameLength) {
        shortestNameLength = candidate.nameLength;
        prices
          ..clear()
          ..add(candidate.price);
      } else if (candidate.nameLength == shortestNameLength) {
        prices.add(candidate.price);
      }
    }

    return prices.length == 1 ? prices.single : null;
  }
}

class _OfficialPriceCandidate {
  final double price;
  final Set<String> nameTokens;
  final Set<String> numberTokens;
  final int nameLength;

  const _OfficialPriceCandidate({
    required this.price,
    required this.nameTokens,
    required this.numberTokens,
    required this.nameLength,
  });
}

Future<void> _yieldToWeb(int index) async {
  if (kIsWeb && index > 0 && index % 256 == 0) {
    await Future<void>.delayed(Duration.zero);
  }
}
