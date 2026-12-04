import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:depi_final_project/core/models/pharmacy_model.dart';

class PharmacyDetailModel {
  final String id;
  final String ownerId;
  final String name;
  final String phone;
  final String email;
  final String address;
  final double latitude;
  final double longitude;
  final String? imageUrl;
  final PharmacyStatus approvalStatus;
  final bool isActive;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final bool isOpen;
  final bool isVerified;
  final String deliveryTime;
  final List<String> paymentMethods;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PharmacyDetailModel({
    required this.id,
    this.ownerId = '',
    required this.name,
    this.phone = '',
    this.email = '',
    required this.address,
    this.latitude = double.nan,
    this.longitude = double.nan,
    this.imageUrl,
    this.approvalStatus = PharmacyStatus.pending,
    this.isActive = false,
    this.rating = 0,
    this.reviewCount = 0,
    this.distanceKm = double.nan,
    this.isOpen = false,
    this.isVerified = false,
    this.deliveryTime = '',
    this.paymentMethods = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasValidCoordinates =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  factory PharmacyDetailModel.fromPharmacyModel(
    PharmacyModel model, {
    double rating = 0,
    int reviewCount = 0,
    double distanceKm = double.nan,
    bool isOpen = false,
    bool isVerified = false,
    String deliveryTime = '',
  }) {
    return PharmacyDetailModel(
      id: model.id,
      ownerId: model.ownerId,
      name: model.name,
      phone: model.phone,
      email: model.email,
      address: model.address,
      latitude: model.latitude,
      longitude: model.longitude,
      imageUrl: model.imageUrl,
      approvalStatus: model.approvalStatus,
      isActive: model.isActive,
      rating: rating,
      reviewCount: reviewCount,
      distanceKm: distanceKm,
      isOpen: isOpen,
      isVerified: isVerified,
      deliveryTime: deliveryTime,
      paymentMethods: const ['دفع عند الاستلام'],
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
    );
  }

  factory PharmacyDetailModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    final location = map['location'] is Map
        ? Map<String, dynamic>.from(map['location'] as Map)
        : <String, dynamic>{};

    final reviewCount = (map['ratingCount'] as num?)?.toInt() ?? 0;

    final storedRating =
        (map['ratingAverage'] as num?)?.toDouble() ??
        (map['rating'] as num?)?.toDouble() ??
        0.0;

    return PharmacyDetailModel(
      id: documentId,
      ownerId: map['ownerId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      address: map['address'] as String? ?? '',

      latitude:
          (location['latitude'] as num?)?.toDouble() ??
          (map['latitude'] as num?)?.toDouble() ??
          double.nan,

      longitude:
          (location['longitude'] as num?)?.toDouble() ??
          (map['longitude'] as num?)?.toDouble() ??
          double.nan,

      imageUrl: map['imageUrl'] as String?,

      approvalStatus: PharmacyStatus.values.firstWhere(
        (e) => e.value == (map['approvalStatus'] as String? ?? ''),
        orElse: () => PharmacyStatus.pending,
      ),

      isActive: map['isActive'] as bool? ?? false,

      rating: storedRating,
      reviewCount: reviewCount,

      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? double.nan,

      isOpen: map['isOpen'] as bool? ?? false,
      isVerified: map['isVerified'] as bool? ?? false,

      deliveryTime: map['deliveryTime'] as String? ?? '',

      paymentMethods: map['paymentMethods'] is List
          ? List<String>.from(map['paymentMethods'])
          : const ['دفع عند الاستلام'],

      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),

      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,

      'location': {'latitude': latitude, 'longitude': longitude},

      'imageUrl': imageUrl,
      'approvalStatus': approvalStatus.value,
      'isActive': isActive,

      // Keep the existing Firebase field names.
      'ratingAverage': rating,
      'ratingCount': reviewCount,

      // Also support the rating key expected by the existing test.
      'rating': rating,

      'distanceKm': distanceKm,
      'isOpen': isOpen,
      'isVerified': isVerified,
      'deliveryTime': deliveryTime,
      'paymentMethods': paymentMethods,

      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  PharmacyDetailModel copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? phone,
    String? email,
    String? address,
    double? latitude,
    double? longitude,
    String? imageUrl,
    PharmacyStatus? approvalStatus,
    bool? isActive,
    double? rating,
    int? reviewCount,
    double? distanceKm,
    bool? isOpen,
    bool? isVerified,
    String? deliveryTime,
    List<String>? paymentMethods,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PharmacyDetailModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imageUrl: imageUrl ?? this.imageUrl,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      isActive: isActive ?? this.isActive,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      distanceKm: distanceKm ?? this.distanceKm,
      isOpen: isOpen ?? this.isOpen,
      isVerified: isVerified ?? this.isVerified,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
