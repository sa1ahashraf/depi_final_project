import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:depi_final_project/core/enums/user_role.dart';

class ChatMessageModel {
  final String id;
  final String senderId;
  final UserRole senderRole;
  final String text;
  final DateTime? createdAt;
  final bool isRead;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.createdAt,
    required this.isRead,
  });

  factory ChatMessageModel.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    final roleValue = map['senderRole'] as String?;
    final role = UserRole.values.firstWhere(
      (value) => value.value == roleValue,
      orElse: () =>
          throw FormatException('نوع مرسل الرسالة غير صالح: $roleValue'),
    );
    final createdAtValue = map['createdAt'];

    return ChatMessageModel(
      id: documentId,
      senderId: map['senderId'] as String? ?? '',
      senderRole: role,
      text: map['text'] as String? ?? '',
      createdAt: createdAtValue is Timestamp
          ? createdAtValue.toDate()
          : createdAtValue is DateTime
          ? createdAtValue
          : null,
      isRead: map['isRead'] as bool? ?? false,
    );
  }
}
