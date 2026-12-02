import 'package:depi_final_project/core/models/user_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_message_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_model.dart';
import 'package:depi_final_project/features/chat/data/models/chat_order_summary.dart';

abstract interface class ChatRepository {
  Future<UserModel> loadCurrentUser();

  Stream<List<ChatModel>> watchConversations(UserModel user);

  Stream<Map<String, ChatOrderSummary>> watchOrderSummaries(UserModel user);

  Future<ChatModel> startOrGetConversation(String pharmacyId);

  Future<ChatModel> getConversation(String chatId);

  Stream<List<ChatMessageModel>> watchMessages(String chatId);

  Future<List<ChatMessageModel>> getOlderMessages({
    required String chatId,
    required DateTime before,
    required int limit,
  });

  Future<void> markMessagesRead(String chatId);

  Future<void> sendMessage(String chatId, String text);
}
