import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:depi_final_project/core/enums/user_role.dart';

class ChatModel {
  final String id;
  final String customerId;
  final String pharmacyId;
  final String customerName;
  final String pharmacyName;
  final String? customerPhotoUrl;
  final String? pharmacyPhotoUrl;
  final String? customerPhone;
  final String? pharmacyPhone;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int customerUnreadCount;
  final int pharmacyUnreadCount;
  final String? orderReference;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ChatModel({
    required this.id,
    required this.customerId,
    required this.pharmacyId,
    required this.customerName,
    required this.pharmacyName,
    this.customerPhotoUrl,
    this.pharmacyPhotoUrl,
    this.customerPhone,
    this.pharmacyPhone,
    this.lastMessage = '',
    this.lastMessageAt,
    this.customerUnreadCount = 0,
    this.pharmacyUnreadCount = 0,
    this.orderReference,
    this.createdAt,
    this.updatedAt,
  });

  ChatModel copyWith({String? pharmacyName}) {
    return ChatModel(
      id: id,
      customerId: customerId,
      pharmacyId: pharmacyId,
      customerName: customerName,
      pharmacyName: pharmacyName ?? this.pharmacyName,
      customerPhotoUrl: customerPhotoUrl,
      pharmacyPhotoUrl: pharmacyPhotoUrl,
      customerPhone: customerPhone,
      pharmacyPhone: pharmacyPhone,
      lastMessage: lastMessage,
      lastMessageAt: lastMessageAt,
      customerUnreadCount: customerUnreadCount,
      pharmacyUnreadCount: pharmacyUnreadCount,
      orderReference: orderReference,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory ChatModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    return ChatModel(
      id: documentId,
      customerId: map['customerId'] as String? ?? '',
      pharmacyId: map['pharmacyId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? 'العميل',
      pharmacyName: map['pharmacyName'] as String? ?? 'الصيدلية',
      customerPhotoUrl: map['customerPhotoUrl'] as String?,
      pharmacyPhotoUrl: map['pharmacyPhotoUrl'] as String?,
      customerPhone: map['customerPhone'] as String?,
      pharmacyPhone: map['pharmacyPhone'] as String?,
      lastMessage: map['lastMessage'] as String? ?? '',
      lastMessageAt: _dateTime(map['lastMessageAt']),
      customerUnreadCount: (map['customerUnreadCount'] as num?)?.toInt() ?? 0,
      pharmacyUnreadCount: (map['pharmacyUnreadCount'] as num?)?.toInt() ?? 0,
      orderReference: map['orderReference'] as String?,
      createdAt: _dateTime(map['createdAt']),
      updatedAt: _dateTime(map['updatedAt']),
    );
  }

  int unreadCountFor(UserRole role) => switch (role) {
    UserRole.customer => customerUnreadCount,
    UserRole.pharmacy => pharmacyUnreadCount,
  };

  String otherNameFor(UserRole role) => switch (role) {
    UserRole.customer => pharmacyName,
    UserRole.pharmacy => customerName,
  };

  String? otherPhotoUrlFor(UserRole role) => switch (role) {
    UserRole.customer => pharmacyPhotoUrl,
    UserRole.pharmacy => customerPhotoUrl,
  };

  String? otherPhoneFor(UserRole role) => switch (role) {
    UserRole.customer => pharmacyPhone,
    UserRole.pharmacy => customerPhone,
  };

  bool matchesSearch(String query, UserRole role, {String? orderReference}) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return [
      otherNameFor(role),
      lastMessage,
      orderReference ?? '',
      this.orderReference ?? '',
    ].any((value) => value.toLowerCase().contains(normalized));
  }

  static DateTime? _dateTime(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
