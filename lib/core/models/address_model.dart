import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/firestore_fields.dart';

class AddressModel {
  final String id;
  final String userId;
  final String label;
  final String address;
  final String phone;
  final double latitude;
  final double longitude;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AddressModel({
    required this.id,
    required this.userId,
    required this.label,
    required this.address,
    required this.phone,
    required this.latitude,
    required this.longitude,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AddressModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    final createdAt = _readDate(map, const ['createdAt']);
    return AddressModel(
      id: documentId,
      userId: _readText(map, const ['userId', 'customerId', 'uid']),
      label: _readText(map, const ['label', 'title', 'type'], fallback: 'المنزل'),
      address: _readAddress(map),
      phone: _readText(map, const ['phone', 'phoneNumber', 'mobile']),
      latitude: _readNumber(map, const ['latitude', 'lat']),
      longitude: _readNumber(map, const ['longitude', 'lng', 'lon']),
      isDefault: map['isDefault'] == true,
      createdAt: createdAt,
      updatedAt: _readDate(map, const ['updatedAt'], fallback: createdAt),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreFields.userId: userId,
      FirestoreFields.label: label,
      FirestoreFields.address: address,
      FirestoreFields.phone: phone,
      FirestoreFields.latitude: latitude,
      FirestoreFields.longitude: longitude,
      FirestoreFields.isDefault: isDefault,
      FirestoreFields.createdAt: Timestamp.fromDate(createdAt),
      FirestoreFields.updatedAt: Timestamp.fromDate(updatedAt),
    };
  }

  static String _readText(
    Map<String, dynamic> map,
    List<String> keys, {
    String fallback = '',
  }) {
    for (final key in keys) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return fallback;
  }

  static String _readAddress(Map<String, dynamic> map) {
    for (final key in const ['address', 'addressLine', 'fullAddress', 'details']) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is Map) {
        final parts = [
          value['formattedAddress'],
          value['street'],
          value['area'],
          value['city'],
        ].whereType<String>().where((part) => part.trim().isNotEmpty);
        final address = parts.join('، ');
        if (address.isNotEmpty) return address;
      }
    }
    return '';
  }

  static double _readNumber(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value is num) return value.toDouble();
      final parsed = double.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return 0;
  }

  static DateTime _readDate(
    Map<String, dynamic> map,
    List<String> keys, {
    DateTime? fallback,
  }) {
    for (final key in keys) {
      final value = map[key];
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return fallback ?? DateTime.now();
  }
}
