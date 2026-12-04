import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:depi_final_project/core/constants/firestore_collections.dart';
import 'package:depi_final_project/core/constants/firestore_fields.dart';
import 'package:depi_final_project/core/enums/order_status.dart';
import 'package:depi_final_project/core/enums/pharmacy_status.dart';
import 'package:depi_final_project/core/enums/user_role.dart';
import 'package:depi_final_project/core/models/pharmacy_model.dart';
import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/core/serivice/firebase_service.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatException implements Exception {
  final String message;

  const ChatException(this.message);

  @override
  String toString() => message;
}

class FirestoreChatDataSource {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirestoreChatDataSource({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseService.auth,
      _firestore = firestore ?? FirebaseService.firestore;

  static String chatIdForPair(String customerId, String pharmacyId) =>
      '${customerId.length}-$customerId-${pharmacyId.length}-$pharmacyId';

  Future<UserModel> loadCurrentUser() async {
    final authUser = _auth.currentUser;
    if (authUser == null) {
      throw const ChatException('سجّل الدخول لاستخدام المحادثات');
    }
    if (!authUser.emailVerified) {
      throw const ChatException('تحقق من بريدك الإلكتروني أولاً');
    }

    final userSnapshot = await _firestore
        .collection(FirestoreCollections.users)
        .doc(authUser.uid)
        .get();
    final userData = userSnapshot.data();
    if (userData == null) {
      throw const ChatException('بيانات الحساب غير موجودة');
    }

    final user = UserModel.fromMap(userData, documentId: userSnapshot.id);
    if (!user.isActive) {
      throw const ChatException('هذا الحساب غير مفعّل');
    }
    if (user.role == UserRole.pharmacy) {
      final pharmacySnapshot = await _firestore
          .collection(FirestoreCollections.pharmacies)
          .doc(user.id)
          .get();
      final pharmacyData = pharmacySnapshot.data();
      if (pharmacyData == null ||
          pharmacyData[FirestoreFields.approvalStatus] !=
              PharmacyStatus.approved.value ||
          pharmacyData[FirestoreFields.isActive] != true) {
        throw const ChatException('حساب الصيدلية غير معتمد أو غير مفعّل');
      }
    }
    return user;
  }

  Stream<List<ChatModel>> watchConversations(UserModel user) {
    final participantField = user.role == UserRole.customer
        ? FirestoreFields.customerId
        : FirestoreFields.pharmacyId;
    final pharmacyNameLookups = <String, Future<String?>>{};

    Future<String?> pharmacyNameFor(String pharmacyId) {
      return pharmacyNameLookups.putIfAbsent(
        pharmacyId,
        () => _loadPharmacyName(pharmacyId),
      );
    }

    return _firestore
        .collection(FirestoreCollections.chats)
        .where(participantField, isEqualTo: user.id)
        .snapshots()
        .asyncMap((snapshot) async {
          final chats = await Future.wait(
            snapshot.docs.map((doc) async {
              final chat = ChatModel.fromMap(doc.data(), documentId: doc.id);
              if (user.role != UserRole.customer) return chat;

              final pharmacyName = await pharmacyNameFor(chat.pharmacyId);
              return chat.copyWith(pharmacyName: pharmacyName ?? 'الصيدلية');
            }),
          );
          chats.sort((a, b) {
            final aDate = a.lastMessageAt ?? a.createdAt;
            final bDate = b.lastMessageAt ?? b.createdAt;
            if (aDate == null) return bDate == null ? 0 : 1;
            if (bDate == null) return -1;
            return bDate.compareTo(aDate);
          });
          return chats;
        });
  }

  Future<String?> _loadPharmacyName(String pharmacyId) async {
    if (pharmacyId.trim().isEmpty) return null;
    try {
      final snapshot = await _firestore
          .collection(FirestoreCollections.pharmacies)
          .doc(pharmacyId)
          .get();
      final name = snapshot.data()?[FirestoreFields.name];
      return name is String && name.trim().isNotEmpty ? name.trim() : null;
    } on FirebaseException catch (error) {
      debugPrint('Loading pharmacy name for chat failed: $error');
      return null;
    }
  }

  Stream<Map<String, ChatOrderSummary>> watchOrderSummaries(UserModel user) {
    final participantField = user.role == UserRole.customer
        ? FirestoreFields.customerId
        : FirestoreFields.pharmacyId;
    return _firestore
        .collection(FirestoreCollections.orders)
        .where(participantField, isEqualTo: user.id)
        .snapshots()
        .map((snapshot) {
          final summaries = <String, ChatOrderSummary>{};
          for (final doc in snapshot.docs) {
            final data = doc.data();
            final customerId = data[FirestoreFields.customerId];
            final pharmacyId = data[FirestoreFields.pharmacyId];
            if (customerId is! String || pharmacyId is! String) continue;

            final statusValue = data[FirestoreFields.status] as String? ?? '';
            final status = OrderStatus.values.firstWhere(
              (value) => value.value == statusValue,
              orElse: () => OrderStatus.cancelled,
            );
            final createdAtValue = data[FirestoreFields.createdAt];
            final createdAt = createdAtValue is Timestamp
                ? createdAtValue.toDate()
                : null;
            final medicineNames = <String>[];
            final items = data[FirestoreFields.items];
            if (items is List) {
              for (final item in items) {
                if (item is Map) {
                  final medicineName = item[FirestoreFields.medicineName];
                  if (medicineName is String && medicineName.isNotEmpty) {
                    medicineNames.add(medicineName);
                  }
                }
              }
            }
            final pairId = chatIdForPair(customerId, pharmacyId);
            summaries[pairId] = (summaries[pairId] ?? const ChatOrderSummary())
                .withOrder(
                  orderId: doc.id,
                  createdAt: createdAt,
                  status: statusValue,
                  isActive: !status.isFinal,
                  medicineNames: medicineNames,
                );
          }
          return summaries;
        });
  }

  Future<ChatModel> startOrGetConversation(String pharmacyId) async {
    final customer = await loadCurrentUser();
    if (customer.role != UserRole.customer) {
      throw const ChatException('بدء المحادثة متاح لحسابات العملاء فقط');
    }

    final pharmacySnapshot = await _firestore
        .collection(FirestoreCollections.pharmacies)
        .doc(pharmacyId)
        .get();
    final pharmacyData = pharmacySnapshot.data();
    if (pharmacyData == null) {
      throw const ChatException('الصيدلية غير موجودة في النظام');
    }
    final pharmacy = PharmacyModel.fromMap(
      pharmacyData,
      documentId: pharmacySnapshot.id,
    );
    if (pharmacy.approvalStatus != PharmacyStatus.approved ||
        !pharmacy.isActive ||
        pharmacy.ownerId != pharmacyId) {
      throw const ChatException('المحادثة متاحة للصيدليات المعتمدة فقط');
    }

    final chatId = chatIdForPair(customer.id, pharmacyId);
    final chatRef = _firestore
        .collection(FirestoreCollections.chats)
        .doc(chatId);

    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(chatRef);
      if (existing.exists) {
        final data = existing.data();
        if (data == null ||
            data[FirestoreFields.customerId] != customer.id ||
            data[FirestoreFields.pharmacyId] != pharmacyId) {
          throw const ChatException('تعذر فتح المحادثة');
        }
        return;
      }

      transaction.set(chatRef, {
        FirestoreFields.customerId: customer.id,
        FirestoreFields.pharmacyId: pharmacyId,
        FirestoreFields.customerName: customer.name,
        FirestoreFields.pharmacyName: pharmacy.name,
        FirestoreFields.customerPhotoUrl: customer.photoUrl,
        FirestoreFields.pharmacyPhotoUrl: pharmacy.imageUrl,
        FirestoreFields.customerPhone: customer.phone,
        FirestoreFields.pharmacyPhone: pharmacy.phone,
        FirestoreFields.lastMessage: '',
        FirestoreFields.lastMessageAt: null,
        FirestoreFields.lastMessageId: null,
        FirestoreFields.customerUnreadCount: 0,
        FirestoreFields.pharmacyUnreadCount: 0,
        FirestoreFields.createdAt: FieldValue.serverTimestamp(),
        FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
      });
    });

    return getConversation(chatId);
  }

  Future<ChatModel> getConversation(String chatId) async {
    final user = await loadCurrentUser();
    final snapshot = await _firestore
        .collection(FirestoreCollections.chats)
        .doc(chatId)
        .get();
    final data = snapshot.data();
    if (data == null) {
      throw const ChatException('لم يتم العثور على هذه المحادثة');
    }
    _ensureParticipant(data, user);
    final chat = ChatModel.fromMap(data, documentId: snapshot.id);
    if (user.role != UserRole.customer) return chat;

    final pharmacyName = await _loadPharmacyName(chat.pharmacyId);
    return chat.copyWith(pharmacyName: pharmacyName ?? 'الصيدلية');
  }

  Stream<List<ChatMessageModel>> watchMessages(String chatId) async* {
    await getConversation(chatId);
    yield* _firestore
        .collection(FirestoreCollections.chats)
        .doc(chatId)
        .collection(FirestoreCollections.messages)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    ChatMessageModel.fromMap(doc.data(), documentId: doc.id),
              )
              .toList(),
        );
  }

  Future<List<ChatMessageModel>> getOlderMessages({
    required String chatId,
    required DateTime before,
    required int limit,
  }) async {
    await getConversation(chatId);
    final snapshot = await _firestore
        .collection(FirestoreCollections.chats)
        .doc(chatId)
        .collection(FirestoreCollections.messages)
        .orderBy('createdAt', descending: true)
        .startAfter([Timestamp.fromDate(before)])
        .limit(limit)
        .get();
    return snapshot.docs
        .map((doc) => ChatMessageModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
  }

  Future<void> markMessagesRead(String chatId) async {
    final user = await loadCurrentUser();
    final chatRef = _firestore
        .collection(FirestoreCollections.chats)
        .doc(chatId);
    final chatSnapshot = await chatRef.get();
    final chatData = chatSnapshot.data();
    if (chatData == null) {
      throw const ChatException('لم يتم العثور على هذه المحادثة');
    }
    _ensureParticipant(chatData, user);

    final otherParticipantId = user.role == UserRole.customer
        ? chatData[FirestoreFields.pharmacyId] as String
        : chatData[FirestoreFields.customerId] as String;
    final messages = await chatRef
        .collection(FirestoreCollections.messages)
        .where(FirestoreFields.senderId, isEqualTo: otherParticipantId)
        .get();
    final unread = messages.docs
        .where((doc) => doc.data()[FirestoreFields.isRead] != true)
        .toList();

    final unreadField = user.role == UserRole.customer
        ? FirestoreFields.customerUnreadCount
        : FirestoreFields.pharmacyUnreadCount;
    if (unread.isEmpty) {
      await chatRef.update({unreadField: 0});
      return;
    }

    for (var start = 0; start < unread.length; start += 450) {
      final end = (start + 450 < unread.length) ? start + 450 : unread.length;
      final batch = _firestore.batch();
      for (final message in unread.sublist(start, end)) {
        batch.update(message.reference, {FirestoreFields.isRead: true});
      }
      if (end == unread.length) {
        batch.update(chatRef, {unreadField: 0});
      }
      await batch.commit();
    }
  }

  Future<void> sendMessage(String chatId, String text) async {
    final normalizedText = text.trim();
    if (normalizedText.isEmpty) {
      throw const ChatException('اكتب رسالة قبل الإرسال');
    }
    if (normalizedText.length > 2000) {
      throw const ChatException('الرسالة أطول من الحد المسموح');
    }

    final user = await loadCurrentUser();
    final chatRef = _firestore
        .collection(FirestoreCollections.chats)
        .doc(chatId);
    final chatSnapshot = await chatRef.get();
    final chatData = chatSnapshot.data();
    if (chatData == null) {
      throw const ChatException('لم يتم العثور على هذه المحادثة');
    }
    _ensureParticipant(chatData, user);

    final messageRef = chatRef.collection(FirestoreCollections.messages).doc();
    final batch = _firestore.batch();
    batch.set(messageRef, {
      FirestoreFields.senderId: user.id,
      FirestoreFields.senderRole: user.role.value,
      FirestoreFields.text: normalizedText,
      FirestoreFields.createdAt: FieldValue.serverTimestamp(),
      FirestoreFields.isRead: false,
    });
    batch.update(chatRef, {
      FirestoreFields.lastMessage: normalizedText,
      FirestoreFields.lastMessageAt: FieldValue.serverTimestamp(),
      FirestoreFields.lastMessageId: messageRef.id,
      FirestoreFields.updatedAt: FieldValue.serverTimestamp(),
      user.role == UserRole.customer
          ? FirestoreFields.pharmacyUnreadCount
          : FirestoreFields.customerUnreadCount: FieldValue.increment(
        1,
      ),
    });
    await batch.commit();
  }

  void _ensureParticipant(Map<String, dynamic> chatData, UserModel user) {
    final isParticipant = user.role == UserRole.customer
        ? chatData[FirestoreFields.customerId] == user.id
        : chatData[FirestoreFields.pharmacyId] == user.id;
    if (!isParticipant) {
      throw const ChatException('ليس لديك صلاحية الوصول إلى هذه المحادثة');
    }
  }
}
